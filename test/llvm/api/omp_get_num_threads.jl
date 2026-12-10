# Translated to Julia from openmp/runtime/test/api/omp_get_num_threads.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_get_num_threads()
    # checks that omp_get_num_threads is equal to the number of
    # threads
    nthreads = 0

    nthreads_lib = -1

    @pragma "omp parallel" begin
        @pragma "omp critical" begin
            nthreads += 1
        end
        @pragma "omp single" begin
            nthreads_lib = omp_get_num_threads()
        end
    end
    return nthreads == nthreads_lib
end

for _ in 1:REPETITIONS
    @test test_omp_get_num_threads()
end
