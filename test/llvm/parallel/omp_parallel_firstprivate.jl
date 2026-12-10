# Translated to Julia from openmp/runtime/test/parallel/omp_parallel_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_parallel_firstprivate()
    sum = 0
    sum1 = 7
    num_threads = 0

    @pragma "omp parallel firstprivate(sum1)" begin
        @pragma "omp for" for i in 1:999
            sum1 = sum1 + i
        end
        @pragma "omp critical" begin
            sum = sum + sum1
            num_threads += 1
        end
    end
    known_sum = (999 * 1000) ÷ 2 + 7 * num_threads
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_firstprivate()
end
