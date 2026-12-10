# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-11.c of GCC.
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

function foo(x::Culonglong, y::Culonglong, z::Culonglong)
    @pragma "omp for schedule(runtime) reduction(task, +: a) \
                     reduction(task, *: b) reduction(task, &: c[2:2])" for i in x:z:y-1
        global a += 1
        b[1] *= 2
        bar(i)
        b[3] *= 3
        c[2] &= ~(Culong(1) << i)
    end
end

function main()
    two = Threads.Atomic{Int}(2)
    foo(Culonglong(two[]), Culonglong(7 * two[]), Culonglong(two[]))
    @test a == 30 && b[1] == 64 && b[2] == (1 << 12) && b[3] == 3 * 3 * 3 * 3 * 3 * 3 &&
          c[1] == ~Culong(0) && c[2] == ~Culong(0x15541554)
    global a = 0
    b[1] = 1
    b[2] = 1
    b[3] = 1
    c[2] = ~Culong(0)
    @pragma "omp parallel" foo(Culonglong(two[]), Culonglong(8 * two[]), Culonglong(two[]))
    @test a == 35 && b[1] == 128 && b[2] == (1 << 14) && b[3] == 3 * 3 * 3 * 3 * 3 * 3 * 3 &&
          c[1] == ~Culong(0) && c[2] == ~Culong(0x55545554)
end

main()
