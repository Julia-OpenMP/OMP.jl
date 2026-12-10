# Translated to Julia from openmp/runtime/test/master/omp_master.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_master()
    nthreads = 0
    executing_thread = -1

    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            @pragma "omp critical" begin
                nthreads += 1
            end
            executing_thread = omp_get_thread_num()
        end
    end
    return nthreads == 1 && executing_thread == 0
end

for _ in 1:REPETITIONS
    @test test_omp_master()
end
