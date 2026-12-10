# Translated to Julia from openmp/runtime/test/worksharing/for/omp_parallel_for_if.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_parallel_for_if()
    control = 0
    num_threads = 0
    sum = 0

    @pragma "omp parallel for private(i) if(control == 1)" for i in 0:LOOPCOUNT
        num_threads = omp_get_num_threads()
        sum = sum + i
    end

    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum && num_threads == 1
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_for_if()
end
