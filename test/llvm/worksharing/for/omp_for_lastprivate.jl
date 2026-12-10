# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_lastprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

sum0::Int = 0
@pragma "omp threadprivate(sum0)"

function test_omp_for_lastprivate()
    sum = 0
    i0 = -1

    @pragma "omp parallel" begin
        global sum0 = 0
        @pragma "omp for schedule(static, 7) lastprivate(i0)" for i in 1:LOOPCOUNT
            global sum0 = sum0 + i
            i0 = i
        end
        @pragma "omp critical" begin
            sum = sum + sum0
        end
    end

    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum && i0 == LOOPCOUNT
end

for _ in 1:REPETITIONS
    @test test_omp_for_lastprivate()
end
