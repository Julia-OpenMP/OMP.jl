# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-16.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

a::Int = 0
const b = [1, 1, 1]
const c = [~Culong(0), ~Culong(0)]

function bar(i)
    @pragma "omp task in_reduction(*: b[1:3]) in_reduction(&: c[2:end]) \
                      in_reduction(+: a)" begin
        global a += 4
        b[2] *= 4
        c[2] &= ~(Culong(1) << (i + 16))
    end
end

function foo(x)
    @pragma "omp scope reduction(task, +: a)" begin
        @pragma "omp scope reduction(task, *: b)" begin
            @pragma "omp scope reduction(task, &: c[2:2])" begin
                @pragma "omp barrier"
                @pragma "omp sections" begin
                    @pragma "omp section" begin
                        global a += 1; b[1] *= 2; bar(2); b[3] *= 3; c[2] &= ~(Culong(1) << 2)
                    end
                    @pragma "omp section" begin
                        b[1] *= 2; bar(4); b[3] *= 3; c[2] &= ~(Culong(1) << 4); global a += 1
                    end
                    @pragma "omp section" begin
                        bar(6); b[3] *= 3; c[2] &= ~(Culong(1) << 6); global a += 1; b[1] *= 2
                    end
                    @pragma "omp section" begin
                        b[3] *= 3; c[2] &= ~(Culong(1) << 8); global a += 1; b[1] *= 2; bar(8)
                    end
                    @pragma "omp section" begin
                        c[2] &= ~(Culong(1) << 10); global a += 1; b[1] *= 2; bar(10); b[3] *= 3
                    end
                    @pragma "omp section" begin
                        global a += 1; b[1] *= 2; b[3] *= 3; c[2] &= ~(Culong(1) << 12); bar(12)
                    end
                    @pragma "omp section" if x != 0
                        global a += 1; b[1] *= 2; b[3] *= 3; bar(14); c[2] &= ~(Culong(1) << 14)
                    end
                end
            end
        end
    end
end

function main()
    one = Threads.Atomic{Int}(1)
    foo(Int(one[] == 0))
    @test a == 30 && b[1] == 64 && b[2] == (1 << 12) && b[3] == 3 * 3 * 3 * 3 * 3 * 3 &&
          c[1] == ~Culong(0) && c[2] == ~Culong(0x15541554)
    global a = 0
    b[1] = 1
    b[2] = 1
    b[3] = 1
    c[2] = ~Culong(0)
    @pragma "omp parallel" foo(one[])
    @test a == 35 && b[1] == 128 && b[2] == (1 << 14) && b[3] == 3 * 3 * 3 * 3 * 3 * 3 * 3 &&
          c[1] == ~Culong(0) && c[2] == ~Culong(0x55545554)
end

main()
