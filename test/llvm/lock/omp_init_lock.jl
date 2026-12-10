# Translated to Julia from openmp/runtime/test/lock/omp_init_lock.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

# This should be slightly less than KMP_I_LOCK_CHUNK, which is 1024
const LOCKS_PER_ITER = 1000
const ITERATIONS = REPETITIONS + 1

# This tests concurrently using locks on one thread while initializing new
# ones on another thread.  This exercises the global lock pool.
function test_omp_init_lock()
    lcks = Vector{omp_lock_t}(undef, ITERATIONS * LOCKS_PER_ITER)
    @pragma "omp parallel for schedule(static) num_threads(NUM_TASKS)" for i in 0:ITERATIONS-1
        my_lcks = i * LOCKS_PER_ITER
        for j in 0:LOCKS_PER_ITER-1
            omp_init_lock(Ref(lcks, my_lcks + j + 1))
        end
        for j in 0:LOCKS_PER_ITER*100-1
            omp_set_lock(Ref(lcks, my_lcks + j % LOCKS_PER_ITER + 1))
            omp_unset_lock(Ref(lcks, my_lcks + j % LOCKS_PER_ITER + 1))
        end
    end
    # Wait until all repetitions are done.  The test is exercising growth of
    # the global lock pool, which does not shrink when no locks are allocated.
    for j in 0:ITERATIONS*LOCKS_PER_ITER-1
        omp_destroy_lock(Ref(lcks, j + 1))
    end

    return 0
end

# No use repeating this test, since it's exercising a private global pool
# which is not reset between test iterations.
@test test_omp_init_lock() == 0
