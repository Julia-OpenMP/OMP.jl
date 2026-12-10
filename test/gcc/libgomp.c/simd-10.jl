# Translated to Julia from libgomp/testsuite/libgomp.c/simd-10.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

s::Int = 0
i::Int = 0
u::Int = 0

function foo()
    global s, i, u
    @pragma "omp for simd schedule(static, 32) reduction(+: s) lastprivate(u)" for outer i in 0:127
        s += 1
        u = i
    end
    # i is the last value of the range (C: 128)
    @test i == 127 && s == 128 && u == 127
end

function main()
    foo()
    return 0
end

main()
