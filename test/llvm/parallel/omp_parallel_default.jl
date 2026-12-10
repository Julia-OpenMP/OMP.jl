# Translated to Julia from openmp/runtime/test/parallel/omp_parallel_default.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_parallel_default()
    local mysum
    sum = 0
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2

    @pragma "omp parallel default(shared) private(i) private(mysum)" begin
        mysum = 0
        @pragma "omp for" for i in 1:LOOPCOUNT
            mysum = mysum + i
        end
        @pragma "omp critical" begin
            sum = sum + mysum
        end
    end
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_default()
end
