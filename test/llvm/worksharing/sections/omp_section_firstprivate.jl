# Translated to Julia from openmp/runtime/test/worksharing/sections/omp_section_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_section_firstprivate()
    sum0 = 11
    sum = 7
    @pragma "omp parallel" begin
        @pragma "omp sections firstprivate(sum0)" begin
            @pragma "omp section" begin
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
        end
    end
    known_sum = 11 * 3 + 7
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_section_firstprivate()
end
