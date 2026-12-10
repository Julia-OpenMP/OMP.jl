# Translated to Julia from tests/directive/tasking/omp_task_dag.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
#            root (out:src)
#          /    |     |    \
#      mid[0] mid[1] mid[2] mid[3]      (in:src, out:mid[k])
#          \    |     |    /
#             sink (in: mid[0..3])
#
# Tokens are distinct scalar addresses (handle-based deps).  The join lists all
# four middle tokens explicitly so it is ordered after every middle task.
using OMP, Test
include("../../common.h.jl")

const W = 4

function test_dag()
    src = 0
    mid = zeros(Int, W)
    mid_done = 0
    sink = -1

    @pragma "omp parallel num_threads(4) shared(src, mid, mid_done, sink)" begin
        @pragma "omp single" begin
            # root
            @pragma "omp task depend(out: src) shared(src) default(none)" begin
                src = 10
            end

            # fan-out
            for k in 0:W-1
                @pragma "omp task depend(in: src) depend(out: mid[k+1]) firstprivate(k) shared(src, mid, mid_done) default(none)" begin
                    @CHECK_EQ(src, 10)
                    mid[k+1] = src + k
                    @pragma "omp atomic" mid_done += 1
                end
            end

            # fan-in: depends on every middle token
            @pragma "omp task depend(in: mid[1], mid[2], mid[3], mid[4]) shared(mid, mid_done, sink) default(none)" begin
                @CHECK_EQ(mid_done, W)
                s = 0
                for k in 0:W-1
                    s += mid[k+1]
                end
                sink = s
            end

            @pragma "omp taskwait"
        end
    end

    expected = 0
    for k in 0:W-1
        expected += 10 + k   # src == 10
    end
    @CHECK_EQ(sink, expected)
end

for r in 1:REPETITIONS
    test_dag()
end
TEST_PASS()
