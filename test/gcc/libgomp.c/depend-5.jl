# Translated to Julia from libgomp/testsuite/libgomp.c/depend-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

@noinline function f1(ifval)
    x = 1
    y = 2
    z = 3
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(inout: x)" begin
                x != 2 && abort()
                x = 3
            end
            @pragma "omp task shared(x) depend(inout: x)" begin
                x != 3 && abort()
                x = 4
            end
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(z) depend(in: z)" z != 3 && abort()
            @pragma "omp task shared(y) depend(in: y)" y != 2 && abort()
            @pragma "omp task shared(y) depend(in: y)" y != 2 && abort()
            @pragma "omp task shared(y) depend(in: y)" y != 2 && abort()
            @pragma "omp task shared(y) depend(in: y)" y != 2 && abort()
            @pragma "omp task if(ifval) shared(x, y) depend(in: x) depend(inout: y)" begin
                (x != 4 || y != 2) && abort()
                y = 3
            end
            if ifval == 0
                # The above if (0) task should have waited till all
                # the tasks with x and y dependencies finish.
                (x != 4 || y != 3) && abort()
                x = 5
                y = 4
            end
            @pragma "omp task shared(z) depend(inout: z)" begin
                z != 3 && abort()
                z = 4
            end
            @pragma "omp task shared(z) depend(inout: z)" begin
                z != 4 && abort()
                z = 5
            end
            @pragma "omp taskwait"
            (x != (ifval != 0 ? 4 : 5) || y != (ifval != 0 ? 3 : 4) || z != 5) && abort()
            @pragma "omp task if(ifval) shared(x, y) depend(in: x) depend(inout: y)" begin
                (x != (ifval != 0 ? 4 : 5) || y != (ifval != 0 ? 3 : 4)) && abort()
            end
        end
    end
end

function main()
    f1(0)
    f1(1)
    return 0
end

main()
@test aborts[] == 0
