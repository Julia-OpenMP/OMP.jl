# Translated to Julia from openmp/runtime/test/barrier/omp_barrier.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_barrier()
    result1 = 0
    result2 = 0

    @pragma "omp parallel" begin
        rank = omp_get_thread_num()
        if rank == 1
            my_sleep(SLEEPTIME / REPETITIONS)  # give 1 sec to whole test
            result2 = 3
        end
        @pragma "omp barrier"
        if rank == 2
            result1 = result2
        end
    end
    return result1 == 3
end

omp_set_dynamic(0)  # prevent runtime to change number of threads
omp_set_num_threads(4)  # the test expects at least 3 threads
for _ in 1:REPETITIONS
    @test test_omp_barrier()
end
