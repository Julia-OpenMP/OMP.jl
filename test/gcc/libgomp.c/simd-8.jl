# Translated to Julia from libgomp/testsuite/libgomp.c/simd-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const a = zeros(Int, 32, 32)
a[1, 1] = 1
mutable struct S
    s::Int
end
@pragma "omp declare reduction((+) : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : Int) combiner(omp_out += omp_in)"

function foo()
    u = 0
    s, t = S(0), S(0)
    @pragma "omp simd aligned(a: 32) reduction(+: s) reduction(foo: t, u) collapse(2)" for i in 0:31
        for j in 0:31
            x = a[i+1, j+1]
            s.s += x
            t.s += x
            u += x
        end
    end
    @test t.s == s.s && u == s.s
    return s.s
end

function main()
    for i in 0:31
        for j in 0:31
            a[i+1, j+1] = j + i ÷ 4
        end
    end
    s = foo()
    @test s == 19456
    return 0
end

main()
