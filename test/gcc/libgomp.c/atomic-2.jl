# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

d::Float64 = 1.5
ld::Float64 = 3

function test()
    global d, ld
    @pragma "omp atomic" d *= 1.25
    @pragma "omp atomic" ld /= 0.75
    @test d == 1.875 && ld == 4.0
end

function main()
    test()
    return 0
end

main()
