# Translated to Julia from openmp/runtime/test/worksharing/for/omp_parallel_for_lastprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_parallel_for_lastprivate()
    sum = 0
    i0 = -1

    @pragma "omp parallel for reduction(+:sum) schedule(static,7) private(i) lastprivate(i0)" for i in 1:LOOPCOUNT
        sum = sum + i
        i0 = i
    end

    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return (known_sum == sum) && (i0 == LOOPCOUNT)
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_for_lastprivate()
end
