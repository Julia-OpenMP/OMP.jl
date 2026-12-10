# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

d::Float64 = 0.0
mutable struct X
    i::Int
    e::Float64
    j::Int
end
const x = X(0, 0.0, 0)

function f1()
    global d
    @pragma "omp atomic" d += 7.5
    @pragma "omp atomic" d *= 2.5
    @pragma "omp atomic" d /= 0.25
end

function f2()
    @pragma "omp atomic" x.e += 7.5
    @pragma "omp atomic" x.e *= 2.5
    @pragma "omp atomic" x.e /= 0.25
end

function main()
    global d = 1.0
    f1()
    @test d == 85.0

    x.e = 1.0
    f2()
    @test x.i == 0 && x.e == 85.0 && x.j == 0
    return 0
end

main()
