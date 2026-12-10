# Translated to Julia from libgomp/testsuite/libgomp.c/lock-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# pthread_barrier_t: spins without yielding, so that a task stays on its thread
mutable struct Barrier
    const count::Int
    @atomic arrived::Int
    @atomic phase::Int
end
Barrier(count) = Barrier(count, 0, 0)

function barrier_wait(b::Barrier)
    phase = @atomic b.phase
    if (@atomic b.arrived += 1) == b.count
        @atomic b.arrived = 0
        @atomic b.phase = phase + 1
    else
        while (@atomic b.phase) == phase
            GC.safepoint()
        end
    end
end

const bar = Barrier(2)
const lock = Ref{omp_nest_lock_t}()

function tf(p::Bool)
    if p
        omp_test_nest_lock(lock) != 1 && abort()
        omp_test_nest_lock(lock) != 2 && abort()
    end
    barrier_wait(bar)
    !p && omp_test_nest_lock(lock) != 0 && abort()
    barrier_wait(bar)
    if p
        omp_test_nest_lock(lock) != 3 && abort()
        omp_unset_nest_lock(lock)
        omp_unset_nest_lock(lock)
        omp_unset_nest_lock(lock)
    end
    barrier_wait(bar)
    if !p
        omp_test_nest_lock(lock) != 1 && abort()
        omp_test_nest_lock(lock) != 2 && abort()
        omp_unset_nest_lock(lock)
        omp_unset_nest_lock(lock)
    end
    return nothing
end

function main()
    omp_init_nest_lock(lock)
    th = Threads.@spawn tf(false)
    tf(true)
    wait(th)
    omp_destroy_nest_lock(lock)
end

main()
@test aborts[] == 0
