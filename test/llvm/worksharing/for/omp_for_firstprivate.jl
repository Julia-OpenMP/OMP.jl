# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

sum1::Int = 0
@pragma "omp threadprivate(sum1)"

function test_omp_for_firstprivate()
    global sum1
    local threadsnum

    sum = 0
    sum0 = 12345
    sum1 = 0

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            threadsnum = omp_get_num_threads()
        end

        @pragma "omp for firstprivate(sum0)" for i in 1:LOOPCOUNT
            sum0 = sum0 + i
            sum1 = sum0
        end

        @pragma "omp critical" begin
            sum = sum + sum1
        end
    end
    known_sum = 12345 * threadsnum + (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_for_firstprivate()
end
