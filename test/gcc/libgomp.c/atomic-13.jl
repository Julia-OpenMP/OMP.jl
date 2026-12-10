# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-13.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

l::Int64 = 0
m::Int64 = 0
i::Cint = 0
j::Cint = 0

function foo()
    global l, m, i, j
    @pragma "omp atomic read" i = l
    @pragma "omp atomic read" m = j
    @test i == 77 && m == 88
    @pragma "omp atomic write" l = 1 + i + 6 * 1
    @pragma "omp atomic write" j = 170 - 170 + m + 1 * 7
    @pragma "omp atomic capture" i = (l += 4)
    @pragma "omp atomic capture" m = (j += 4)
    @test i == 88 && m == 99
    @pragma "omp atomic capture" begin
        i = l
        l += 4
    end
    @pragma "omp atomic capture" begin
        m = j
        j += 4
    end
    @test i == 88 && m == 99
    @pragma "omp atomic capture" begin
        l += 4
        i = l
    end
    @pragma "omp atomic capture" begin
        j += 4
        m = j
    end
    @test i == 96 && m == 107
end

function main()
    global l = 77
    global j = 88
    foo()
    return 0
end

main()
