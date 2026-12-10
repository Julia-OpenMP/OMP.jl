# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100
const EPS = 0.0000000000000001

function init(a, a_ref, b, n)
    s = -1
    for i in 0:n-1
        a[i+1] = i * i * s
        a_ref[i+1] = a[i+1]
        b[i+1] = i + i
        s = -s
    end
end

function work(a, b, n)
    tmp = 0.0
    sum = 0.0
    @pragma "omp simd private(tmp) reduction(+: sum)" for i in 0:n-1
        tmp = a[i+1] + b[i+1]
        sum += tmp
    end
    return sum
end

function work_ref(a, b, n)
    sum = 0.0
    for i in 0:n-1
        tmp = a[i+1] + b[i+1]
        sum += tmp
    end
    return sum
end

function main()
    a, a_ref, b = Vector{Float64}(undef, N), Vector{Float64}(undef, N), Vector{Float64}(undef, N)

    init(a, a_ref, b, N)

    res = work(a, b, N)
    ref = work_ref(a_ref, b, N)

    diff = res - ref

    @test !(diff > EPS || -diff > EPS)
end

main()
