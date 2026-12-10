# Translated to Julia from openmp/runtime/test/critical/omp_critical.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_critical()
    sum = 0
    @pragma "omp parallel" begin
        mysum = 0
        @pragma "omp for" for i in 0:999
            mysum = mysum + i
        end

        @pragma "omp critical" sum = mysum + sum
    end
    known_sum = 999 * 1000 ÷ 2
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_critical()
end
