# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/atomic-18.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/64824
using OMP, Test

function f1()
    local a::Int16
    b::Int16 = 1
    c::Cint = 3
    @pragma "omp atomic capture" a = (b = c << b)
    @test b == 6 && a == 6
end

function f2()
    local a::Int16
    b::Int16 = 1
    c::Cint = 3
    @pragma "omp atomic capture" a = (b = c + b)
    @test b == 4 && a == 4
end

function f3()
    local a::Int16
    b::Int16 = 1
    c::Clonglong = 3
    @pragma "omp atomic capture" a = (b = c + b)
    @test b == 4 && a == 4
end

function f4()
    local a::Cchar
    b::Cchar = 1
    c::Clonglong = 3
    @pragma "omp atomic capture" a = (b = c << b)
    @test b == 6 && a == 6
end

function main()
    f1()
    f2()
    f3()
    f4()
end

main()
