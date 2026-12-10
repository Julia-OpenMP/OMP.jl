# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskwait-depend-nowait-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    a = Vector{Int}(undef, 64)
    b = 1
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp taskwait depend(in: a) nowait"
            @pragma "omp taskwait depend(in: a) nowait"
            @pragma "omp taskwait"
            @pragma "omp taskgroup" begin
                @pragma "omp taskwait depend(in: a) nowait"
                @pragma "omp taskwait depend(in: a) nowait"
            end
            for i in 0:63
                @pragma "omp task depend(in: a) shared(a)" a[i+1] = i
            end
            @pragma "omp taskwait depend(inout: a) nowait"
            for i in 0:63
                @pragma "omp task depend(inoutset: a) shared(a)" if a[i+1] != i
                    abort()
                else
                    a[i+1] = 2 * i + 1
                end
            end
            @pragma "omp taskwait nowait depend(out: a) depend(in: b)"
            @pragma "omp taskwait depend(inout: b)"
            for i in 0:63
                a[i+1] != 2 * i + 1 && abort()
            end
        end
    end
end

main()
@test aborts[] == 0
