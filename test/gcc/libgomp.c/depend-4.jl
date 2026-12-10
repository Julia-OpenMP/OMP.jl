# Translated to Julia from libgomp/testsuite/libgomp.c/depend-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            y = 2
            z = 3
            @pragma "omp taskgroup" begin
                @pragma "omp task shared(x, y, z) depend(inout: x, y) depend(in: z) if(x > 10)" begin
                    (x != 1 || y != 2 || z != 3) && abort()
                    x = 4
                    y = 5
                end
                # The above task has depend clauses, but no dependencies
                # on earlier tasks, and is if (0), so must be scheduled
                # immediately.
                (x != 4 || y != 5) && abort()
            end
            @pragma "omp taskgroup" begin
                @pragma "omp task shared(x, y) depend(in: x, y)" begin
                    Libc.systemsleep(0.010)
                    (x != 4 || y != 5 || z != 3) && abort()
                end
                @pragma "omp task shared(x, y) depend(in: x, y)" begin
                    Libc.systemsleep(0.010)
                    (x != 4 || y != 5 || z != 3) && abort()
                end
                @pragma "omp task shared(x, y, z) depend(inout: x, y) depend(in: z) if(x > 10)" begin
                    (x != 4 || y != 5 || z != 3) && abort()
                    x = 6
                    y = 7
                end
                # The above task has depend clauses, and may have dependencies
                # on earlier tasks, while it is if (0), it can be deferred.
            end
            (x != 6 || y != 7) && abort()
        end
    end
    return 0
end

main()
@test aborts[] == 0
