# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskwait-depend-nowait-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    a = Vector{Int}(undef, 48)
    b = 1
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp barrier"
        @pragma "omp single" begin
            for i in 0:47
                @pragma "omp task depend(in: a) shared(a)" a[i+1] = i
            end
            for i in 0:31
                @pragma "omp taskwait depend(inout: a) nowait"
            end
            @pragma "omp taskwait"
            for i in 0:47
                a[i+1] != i && abort()
            end
            for i in 0:47
                @pragma "omp task depend(in: a) shared(a)" a[i+1] = 2 * i + 1
            end
            @pragma "omp taskgroup" begin
                @pragma "omp taskwait depend(inoutset: a) nowait"
                @pragma "omp taskgroup" begin
                    @pragma "omp taskwait depend(inoutset: a) nowait"
                end
            end
            for i in 0:47
                a[i+1] != 2 * i + 1 && abort()
            end
            @pragma "omp task depend(in: a) shared(a)" Libc.systemsleep(0.005)
            @pragma "omp taskgroup" begin
                @pragma "omp taskwait depend(inout: a) nowait"
            end
        end
    end
end

main()
@test aborts[] == 0
