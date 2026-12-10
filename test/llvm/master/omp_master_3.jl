# Translated to Julia from openmp/runtime/test/master/omp_master_3.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_master_3()
    tid_result = 0  # counts up the number of wrong thread no. for
                    # the master thread. (Must be 0)
    nthreads = 0
    executing_thread = -1

    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            tid = omp_get_thread_num()
            if tid != 0
                @pragma "omp critical" begin
                    tid_result += 1
                end
            end
            @pragma "omp critical" begin
                nthreads += 1
            end
            executing_thread = omp_get_thread_num()
        end
    end
    return nthreads == 1 && executing_thread == 0 && tid_result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_master_3()
end
