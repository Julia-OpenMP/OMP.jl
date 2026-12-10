# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

a::Int = 0
b::Int = 1

function foo()
    for i in 0:1
        @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
            global a += 7
            global b *= 2
        end
    end
end

function main()
    c = 0
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            d = 1
            @pragma "omp taskgroup task_reduction(+: a, c) task_reduction(*: b, d)" begin
                for i in 0:3
                    @pragma "omp task in_reduction(+: a, c) in_reduction(*: b, d)" begin
                        global a += 7
                        global b *= 2
                        for j in 0:1
                            @pragma "omp task in_reduction(+: a, c) in_reduction(*: b, d)" begin
                                global a += 7
                                global b *= 2
                                c += 9
                                d *= 3
                                foo()
                            end
                        end
                        c += 9
                        d *= 3
                    end
                end
            end
            THREEP4 = 3 * 3 * 3 * 3
            d != THREEP4 * THREEP4 * THREEP4 && abort()
        end
    end
    @test a == 28 * 7 && b == 1 << 28 && c == 12 * 9
end

main()
@test aborts[] == 0
