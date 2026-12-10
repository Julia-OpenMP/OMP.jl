# Translated to Julia from libgomp/testsuite/libgomp.c/simd-11.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

s::Int = 0
i::Int = 0
j::Int = 0
u::Int = 0

function foo()
    global s, i, j, u
    @pragma "omp for simd schedule(static, 32) reduction(+: s) lastprivate(u) collapse(2)" for outer i in 0:15
        for outer j in 0:15
            s += 1
            u = i + j
        end
    end
    # i and j are the last values of the ranges (C: 16)
    @test i == 15 && j == 15 && s == 256 && u == 30
end

function main()
    foo()
    return 0
end

main()
