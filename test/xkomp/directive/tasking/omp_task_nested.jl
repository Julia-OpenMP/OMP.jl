# Translated to Julia from tests/directive/tasking/omp_task_nested.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Divide-and-conquer tree sum: every internal node spawns two child tasks and
# joins them with taskwait.  Exercises recursive task creation and per-level
# taskwait, which the flat omp_task.cc does not.
using OMP, Test
include("../../common.h.jl")

const N = 256
const THRESH = 8

function tree_sum(a, lo, hi)
    if hi - lo <= THRESH
        s = 0
        for i in lo:hi-1
            s += a[i+1]
        end
        return s
    end

    mid = (lo + hi) ÷ 2
    left, right = 0, 0

    @pragma "omp task shared(left) firstprivate(a, lo, mid) default(none)" left = tree_sum(a, lo, mid)

    @pragma "omp task shared(right) firstprivate(a, mid, hi) default(none)" right = tree_sum(a, mid, hi)

    @pragma "omp taskwait"
    return left + right
end

function main()
    a = zeros(Int, N)
    for i in 0:N-1
        a[i+1] = i
    end

    expected = N * (N - 1) ÷ 2

    for r in 1:REPETITIONS
        result = -1

        @pragma "omp parallel num_threads(4) shared(result, a)" begin
            @pragma "omp single" result = tree_sum(a, 0, N)
        end

        @CHECK_EQ(result, expected)
    end

    TEST_PASS()
end

main()
