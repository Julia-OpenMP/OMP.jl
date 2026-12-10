# Translated to Julia from openmp/runtime/test/flush/omp_flush.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_flush()
    local dummy

    result1 = 0
    result2 = 0

    @pragma "omp parallel" begin
        rank = omp_get_thread_num()
        @pragma "omp barrier"
        if rank == 1
            result2 = 3
            @pragma "omp flush(result2)"
            dummy = result2
        end
        if rank == 0
            my_sleep(SLEEPTIME)
            @pragma "omp flush(result2)"
            result1 = result2
        end
    end
    return result1 == result2 && result2 == dummy && result2 == 3
end

# the test requires more than 1 thread to pass
omp_set_dynamic(0)  # disable dynamic adjustment of threads
if omp_get_max_threads() == 1
    omp_set_num_threads(2)  # set 2 threads if no HW resources available
end

for _ in 1:REPETITIONS
    @test test_omp_flush()
end
