# Translated to Julia from libgomp/testsuite/libgomp.c/depend-3.c of GCC.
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
            @pragma "omp taskgroup" begin
                @pragma "omp task shared(x) depend(in: x)" begin
                    Libc.systemsleep(0.010)
                    x != 1 && abort()
                end
                @pragma "omp taskgroup" begin
                    @pragma "omp task shared(x) depend(in: x)" begin
                        Libc.systemsleep(0.015)
                        x != 1 && abort()
                    end
                    @pragma "omp task shared(y) depend(inout: y)" begin
                        y != 2 && abort()
                        y = 3
                    end
                    @pragma "omp taskgroup" begin
                        @pragma "omp task shared(x) depend(in: x)" begin
                            Libc.systemsleep(0.013)
                            x != 1 && abort()
                        end
                        @pragma "omp taskgroup" begin
                            @pragma "omp task shared(x) depend(out: x)" x = 2
                        end
                    end
                end
            end
        end
    end
    return 0
end

main()
@test aborts[] == 0
