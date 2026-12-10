# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-10.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

x1::Cint = 0
x2::Cint = 0
x3::Cint = 0
x4::Cint = 0
x5::Cint = 0
y6::Cint = 9
y2::Cint = 0
y3::Cint = 0
y4::Cint = 0
y5::Cint = 0
z1::UInt8 = 0
z2::UInt8 = 0
z3::UInt8 = 0
z4::UInt8 = 0
z5::UInt8 = 0
a1::Float32 = 0
a2::Float32 = 0
a3::Float32 = 0
a4::Float32 = 0

function f1()
    global x1, x2, x3, x4, x5
    @pragma "omp atomic" x1 += 1
    @pragma "omp atomic" x2 -= 1
    @pragma "omp atomic" x3 += 1
    @pragma "omp atomic" x4 -= 1
    @pragma "omp atomic" x5 += 1
    @pragma "omp atomic" x1 -= y6
    @pragma "omp atomic" x2 |= 1
    @pragma "omp atomic" x3 &= 1
    @pragma "omp atomic" x4 ⊻= 1
    @pragma "omp atomic" x5 *= 3
    @pragma "omp atomic" x1 ÷= 3
    @pragma "omp atomic" x2 ÷= 3
    @pragma "omp atomic" x3 <<= 3
    @pragma "omp atomic" x4 >>= 3
end

function f2()
    global y6, y2, y3, y4, y5
    @pragma "omp atomic" y6 += 1
    @pragma "omp atomic" y2 -= 1
    @pragma "omp atomic" y3 += 1
    @pragma "omp atomic" y4 -= 1
    @pragma "omp atomic" y5 += 1
    @pragma "omp atomic" y6 -= x1
    @pragma "omp atomic" y2 |= 1
    @pragma "omp atomic" y3 &= 1
    @pragma "omp atomic" y4 ⊻= 1
    @pragma "omp atomic" y5 *= 3
    @pragma "omp atomic" y6 ÷= 3
    @pragma "omp atomic" y2 ÷= 3
    @pragma "omp atomic" y3 <<= 3
    @pragma "omp atomic" y4 >>= 3
end

function f3()
    global z1, z2, z3, z4, z5
    @pragma "omp atomic" z1 += 0x01
    @pragma "omp atomic" z2 -= 0x01
    @pragma "omp atomic" z3 += 0x01
    @pragma "omp atomic" z4 -= 0x01
    @pragma "omp atomic" z5 += 0x01
    @pragma "omp atomic" z1 |= 0x01
    @pragma "omp atomic" z2 &= 0x01
    @pragma "omp atomic" z3 ⊻= 0x01
    @pragma "omp atomic" z4 *= 0x03
    @pragma "omp atomic" z5 ÷= 0x03
    @pragma "omp atomic" z1 ÷= 0x03
    @pragma "omp atomic" z2 <<= 3
    @pragma "omp atomic" z3 >>= 3
end

function f4()
    global a1, a2, a3, a4
    @pragma "omp atomic" a1 += 8.0
    @pragma "omp atomic" a2 *= 3.5
    @pragma "omp atomic" a3 -= a1 + a2
    @pragma "omp atomic" a4 /= 2.0
end

function main()
    global a1, a2, a3, a4
    f1()
    @test x1 == -2 && x2 == 0 && x3 == 8 && x4 == -1 && x5 == 3
    f2()
    @test y6 == 4 && y2 == 0 && y3 == 8 && y4 == -1 && y5 == 3
    f3()
    @test z1 == 0 && z2 == 8 && z3 == 0 && z4 == 253 && z5 == 0
    a1 = 7
    a2 = 10
    a3 = 11
    a4 = 13
    f4()
    @test a1 == 15.0 && a2 == 35.0 && a3 == -39.0 && a4 == 6.5
    return 0
end

main()
