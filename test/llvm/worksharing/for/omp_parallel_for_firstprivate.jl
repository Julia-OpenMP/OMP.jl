# Translated to Julia from openmp/runtime/test/worksharing/for/omp_parallel_for_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_parallel_for_firstprivate()
    sum = 0
    i2 = 3

    @pragma "omp parallel for reduction(+:sum) private(i) firstprivate(i2)" for i in 1:LOOPCOUNT
        sum = sum + (i + i2)
    end

    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2 + i2 * LOOPCOUNT
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_for_firstprivate()
end
