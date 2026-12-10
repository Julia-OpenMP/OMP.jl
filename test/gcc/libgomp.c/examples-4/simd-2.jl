# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100
const EPS = 0.0000000000000001

function init(a, a_ref, b, n)
    for i in 0:N-1
        a[i+1] = i
        a_ref[i+1] = i
        b[i+1] = N - i
    end
end

@pragma "omp declare simd uniform(fact)" function add1(a, b, fact)
    c = a + b + fact
    return c
end

@pragma "omp declare simd uniform(a, b, fact) linear(i: 1)" function add2(a, b, i, fact)
    c = a[i+1] + b[i+1] + fact
    return c
end

@pragma "omp declare simd uniform(fact) linear(a, b: 1)" function add3(a, b, fact)
    c = a[] + b[] + fact
    return c
end

function work(a, b, n)
    tmp = 0.0
    @pragma "omp simd private(tmp)" for i in 0:n-1
        tmp = add1(a[i+1], b[i+1], 1.0)
        a[i+1] = add2(a, b, i, 1.0) + tmp
        a[i+1] = add3(Ref(a, i + 1), Ref(b, i + 1), 1.0)
    end
end

function work_ref(a, b, n)
    for i in 0:n-1
        tmp = add1(a[i+1], b[i+1], 1.0)
        a[i+1] = add2(a, b, i, 1.0) + tmp
        a[i+1] = add3(Ref(a, i + 1), Ref(b, i + 1), 1.0)
    end
end

function check(a, b)
    for i in 0:N-1
        @test !(a[i+1] - b[i+1] > EPS || b[i+1] - a[i+1] > EPS)
    end
end

function main()
    a, a_ref, b = Vector{Float64}(undef, N), Vector{Float64}(undef, N), Vector{Float64}(undef, N)

    init(a, a_ref, b, N)

    work(a, b, N)
    work_ref(a_ref, b, N)

    check(a, a_ref)
end

main()
