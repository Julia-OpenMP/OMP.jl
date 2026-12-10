# Translated to Julia from libgomp/testsuite/libgomp.c/icv-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# pthread_barrier_t: spins without yielding, so that a task stays on its thread (and ICVs)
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

function tf(p::Bool)
    if p
        omp_set_num_threads(3)
    end
    barrier_wait(bar)
    if !p
        omp_set_num_threads(6)
    end
    barrier_wait(bar)
    omp_set_dynamic(0)
    omp_get_max_threads() != (p ? 3 : 6) && abort()
    l = 0
    @pragma "omp parallel num_threads(6) reduction(|: l)" begin
        l |= omp_get_max_threads() != (p ? 3 : 6)
        omp_set_num_threads((p ? 3 : 6) + omp_get_thread_num())
        l |= omp_get_max_threads() != ((p ? 3 : 6) + omp_get_thread_num())
    end
    l != 0 && abort()
    return nothing
end

function main()
    th = Threads.@spawn tf(false)
    tf(true)
    wait(th)
end

main()
@test aborts[] == 0
