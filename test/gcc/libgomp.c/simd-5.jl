# Translated to Julia from libgomp/testsuite/libgomp.c/simd-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const a = [1; zeros(Int, 1023)]
mutable struct S
    s::Int
end
@pragma "omp declare reduction((+) : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : Int) combiner(omp_out += omp_in)"

function foo()
    u, q = 0, 0
    s, t = S(0), S(0)
    @pragma "omp simd aligned(a: 32) reduction(+: s, q) reduction(foo: t, u) safelen(1)" for i in 0:1023
        x = a[i+1]
        s.s += x
        t.s += x
        u += x
        q += 1
    end
    @test t.s == s.s && u == s.s && q == 1024
    return s.s
end

function main()
    for i in 0:1023
        a[i+1] = (i & 31) + i ÷ 128
    end
    s = foo()
    @test s == 19456
    return 0
end

main()
