# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100
const EPS = 0.000001

function init(b, y, n)
    s = -1
    for i in 0:N-1
        b[i+1] = i * i * s
        y[i+1] = b[i+1] * 0.1f0
        s = -s
    end
end

@pragma "omp declare simd linear(p: 1) notinbranch" function foo(p)
    p[] = p[] + 10
    return p[]
end

function myaddint(a, b, n)
    @pragma "omp simd" for i in 0:n-1
        a[i+1] = foo(Ref(b, i + 1))  # foo is not called under a condition
    end
    return a[n]
end

function myaddint_ref(a, b, n)
    for i in 0:n-1
        a[i+1] = foo(Ref(b, i + 1))
    end
    return a[n]
end

@pragma "omp declare simd linear(p: 1) inbranch" function goo(p)
    p[] = p[] + 18.5f0
    return p[]
end

function myaddfloat(x, y, n)
    @pragma "omp simd" for i in 0:n-1
        x[i+1] = (x[i+1] > y[i+1]) ? goo(Ref(y, i + 1)) : y[i+1]
        # goo is called under the condition (or within a branch)
    end
    return x[n]
end

function myaddfloat_ref(x, y, n)
    for i in 0:n-1
        x[i+1] = (x[i+1] > y[i+1]) ? goo(Ref(y, i + 1)) : y[i+1]
    end
    return x[n]
end

function check_addint(a, b)
    for i in 0:N-1
        @test a[i+1] == b[i+1]
    end
end

function check_addfloat(a, b)
    for i in 0:N-1
        @test !(a[i+1] - b[i+1] > EPS || b[i+1] - a[i+1] > EPS)
    end
end

function main()
    a, a_ref, b = Vector{Int}(undef, N), Vector{Int}(undef, N), Vector{Int}(undef, N)
    x, x_ref, y = Vector{Float32}(undef, N), Vector{Float32}(undef, N), Vector{Float32}(undef, N)

    init(a, x, N)
    init(b, y, N)
    myaddint(a, b, N)
    myaddfloat(x, y, N)

    init(a_ref, x_ref, N)
    init(b, y, N)
    myaddint_ref(a_ref, b, N)
    myaddfloat_ref(x_ref, y, N)

    check_addint(a, a_ref)
    check_addfloat(x, x_ref)
end

main()
