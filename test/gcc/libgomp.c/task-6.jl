# Translated to Julia from libgomp/testsuite/libgomp.c/task-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    x, y = 0, 0
    @pragma "omp parallel shared(x, y)" begin
        @pragma "omp masked" begin
            @pragma "omp task depend(out: y) shared(x, y)" begin
                Libc.systemsleep(1)
                x = 1
                y = 1
            end
            @pragma "omp task depend(inout: y) shared(x, y)" begin
                if x != 1 || y != 1
                    abort()
                end
                y += 1
            end
        end
    end
    @test x == 1 && y == 2
    x = 0
    y = 0
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            @pragma "omp task depend(out: y)" begin
                Libc.systemsleep(1)
                x = 1
                y = 1
            end
            @pragma "omp task depend(inout: y)" begin
                if x != 1 || y != 1
                    abort()
                end
                y += 1
            end
        end
    end
    @test x == 1 && y == 2
end

main()
@test aborts[] == 0
