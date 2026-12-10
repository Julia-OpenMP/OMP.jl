# Translated to Julia from openmp/runtime/test/worksharing/sections/omp_section_lastprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_section_lastprivate()
    i0 = -1
    sum = 0
    sum0 = 0

    @pragma "omp parallel" begin
        @pragma "omp sections lastprivate(i0) private(i,sum0)" begin
            @pragma "omp section" begin
                sum0 = 0
                for i in 1:399
                    sum0 = sum0 + i
                    i0 = i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                sum0 = 0
                for i in 400:699
                    sum0 = sum0 + i
                    i0 = i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
            @pragma "omp section" begin
                sum0 = 0
                for i in 700:999
                    sum0 = sum0 + i
                    i0 = i
                end
                @pragma "omp critical" begin
                    sum = sum + sum0
                end
            end
        end
    end
    known_sum = (999 * 1000) ÷ 2
    return (known_sum == sum) && (i0 == 999)
end

for _ in 1:REPETITIONS
    @test test_omp_section_lastprivate()
end
