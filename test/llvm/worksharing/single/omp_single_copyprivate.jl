# Translated to Julia from openmp/runtime/test/worksharing/single/omp_single_copyprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

j::Int = 0
@pragma "omp threadprivate(j)"

function test_omp_single_copyprivate()
    global j
    result = 0
    nr_iterations = 0
    @pragma "omp parallel num_threads(4)" begin
        for i in 0:LOOPCOUNT-1
            @pragma "omp single copyprivate(j)" begin
                nr_iterations += 1
                j = i
            end
            @pragma "omp critical" begin
                result = result + j - i
            end
            @pragma "omp barrier"
        end
    end
    return (result == 0) && (nr_iterations == LOOPCOUNT)
end

for _ in 1:REPETITIONS
    @test test_omp_single_copyprivate()
end
