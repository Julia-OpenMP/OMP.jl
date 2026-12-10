# Translated to Julia from tests/directive/composite/omp_producer_consumer.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# A 3-stage per-item pipeline expressed as a task DAG:
#     gen(out:a) -> transform(in:a,out:b) -> finalize(in:b,out:c)
# Stages of the same item are ordered by handle-based dependences; different
# items are independent and may run concurrently.
using OMP, Test
include("../../common.h.jl")

const ITEMS = 16

function test_pipeline()
    a = zeros(Int, ITEMS)
    b = zeros(Int, ITEMS)
    c = zeros(Int, ITEMS)

    @pragma "omp parallel num_threads(4) shared(a, b, c)" begin
        @pragma "omp single" begin
            for s in 0:ITEMS-1
                @pragma "omp task depend(out: a[s+1]) firstprivate(s) shared(a) default(none)" a[s+1] = s

                @pragma "omp task depend(in: a[s+1]) depend(out: b[s+1]) firstprivate(s) shared(a, b) default(none)" begin
                    @CHECK_EQ(a[s+1], s)
                    b[s+1] = a[s+1] * 2
                end

                @pragma "omp task depend(in: b[s+1]) depend(out: c[s+1]) firstprivate(s) shared(b, c) default(none)" begin
                    @CHECK_EQ(b[s+1], s * 2)
                    c[s+1] = b[s+1] + 1
                end
            end
            @pragma "omp taskwait"
        end
    end

    for s in 0:ITEMS-1
        @CHECK_EQ(c[s+1], s * 2 + 1)
    end
end

for r in 1:REPETITIONS
    test_pipeline()
end
TEST_PASS()
