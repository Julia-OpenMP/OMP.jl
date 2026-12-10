# Translated to Julia from openmp/runtime/test/threadprivate/omp_threadprivate_for.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

i::Int = 0
@pragma "omp threadprivate(i)"

function test_omp_threadprivate_for()
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    sum = 0

    @pragma "omp parallel" begin
        sum0 = 0
        @pragma "omp for" for i0 in 1:LOOPCOUNT
            global i = i0
            sum0 = sum0 + i
        end
        @pragma "omp critical" begin
            sum = sum + sum0
        end
    end

    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_threadprivate_for()
end
