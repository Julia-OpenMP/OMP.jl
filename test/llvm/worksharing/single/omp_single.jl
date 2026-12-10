# Translated to Julia from openmp/runtime/test/worksharing/single/omp_single.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_single()
    nr_threads_in_single = 0
    result = 0
    nr_iterations = 0

    @pragma "omp parallel private(i)" begin
        for i in 0:LOOPCOUNT-1
            @pragma "omp single" begin
                @pragma "omp flush"
                nr_threads_in_single += 1
                @pragma "omp flush"
                nr_iterations += 1
                nr_threads_in_single -= 1
                result = result + nr_threads_in_single
            end
        end
    end
    return (result == 0) && (nr_iterations == LOOPCOUNT)
end

for _ in 1:REPETITIONS
    @test test_omp_single()
end
