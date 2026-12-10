# Translated to Julia from libgomp/testsuite/libgomp.c/simd-9.c of GCC.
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
    local i, j
    s, t = S(0), S(0)
    @pragma "omp simd aligned(a: 32) lastprivate(i, j) reduction(+: s) reduction(foo: t, u) collapse(2)" for outer i in 0:31
        for outer j in 0:31
            # int *q = &i; int *r = &j; omitted: no address of a variable in Julia
            x = a[i+1, j+1]
            s.s += x
            t.s += x
            u += x
        end
    end
    # i and j are the last values of the ranges (C: 32)
    @test t.s == s.s && u == s.s && i == 31 && j == 31
    return s.s
end

function bar()
    u = 0
    local i, j
    s, t = S(0), S(0)
    @pragma "omp simd aligned(a:32)reduction(+:s)reduction(foo:t,u)collapse(2)" for outer i in 0:31
        for outer j in 0:31
            # int *q = &i; int *r = &j; omitted: no address of a variable in Julia
            x = a[i+1, j+1]
            s.s += x
            t.s += x
            u += x
        end
    end
    # i and j are the last values of the ranges (C: 32)
    @test t.s == s.s && u == s.s && i == 31 && j == 31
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
    @test bar() == 19456
    return 0
end

main()
