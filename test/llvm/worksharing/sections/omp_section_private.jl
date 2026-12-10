# Translated to Julia from openmp/runtime/test/worksharing/sections/omp_section_private.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_section_private()
    sum = 7
    sum0 = 0

    @pragma "omp parallel" begin
        @pragma "omp sections private(sum0,i)" begin
            @pragma "omp section" begin
                sum0 = 0
                for i in 1:399
                    sum0 = sum0 + i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                sum0 = 0
                for i in 400:699
                    sum0 = sum0 + i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                sum0 = 0
                for i in 700:999
                    sum0 = sum0 + i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
        end
    end
    known_sum = (999 * 1000) ÷ 2 + 7
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_section_private()
end
