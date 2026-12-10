# Translated to Julia from openmp/runtime/test/critical/omp_critical_with_hint.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_critical(iter)
    sum = 0
    @pragma "omp parallel" begin
        mysum = 0
        @pragma "omp for" for i in 0:999
            mysum = mysum + i
        end

        if iter % 4 == 0
            @pragma "omp critical(c0) hint(omp_sync_hint_uncontended)" sum = mysum + sum
        elseif iter % 4 == 1
            @pragma "omp critical(c1) hint(omp_sync_hint_contended)" sum = mysum + sum
        elseif iter % 4 == 2
            @pragma "omp critical(c2) hint(omp_sync_hint_nonspeculative)" sum = mysum + sum
        elseif iter % 4 == 3
            @pragma "omp critical(c3) hint(omp_sync_hint_speculative)" sum = mysum + sum
        end
    end
    known_sum = 999 * 1000 ÷ 2
    return known_sum == sum
end

for i in 0:4*REPETITIONS-1
    @test test_omp_critical(i)
end
