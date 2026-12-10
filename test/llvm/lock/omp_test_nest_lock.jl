# Translated to Julia from openmp/runtime/test/lock/omp_test_nest_lock.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

const lck = Ref{omp_nest_lock_t}()

function test_omp_test_nest_lock()
    nr_threads_in_single = 0
    result = 0
    nr_iterations = 0

    omp_init_nest_lock(lck)
    @pragma "omp parallel shared(lck)" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            while omp_test_nest_lock(lck) == 0 end
            @pragma "omp flush"
            nr_threads_in_single += 1
            @pragma "omp flush"
            nr_iterations += 1
            nr_threads_in_single -= 1
            result = result + nr_threads_in_single
            omp_unset_nest_lock(lck)
        end
    end
    omp_destroy_nest_lock(lck)

    return result == 0 && nr_iterations == LOOPCOUNT
end

for _ in 1:REPETITIONS
    @test test_omp_test_nest_lock()
end
