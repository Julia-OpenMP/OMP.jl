# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 128
const M = 16
const EPS = 0.0000000000000001
const SAFELEN = 16

function init(a, b, n)
    s = -1
    for i in 0:n-1
        a[i+1] = i * i * s
        b[i+1] = a[i+1]
        s = -s
    end
end

function work(b, n, m)
    @pragma "omp simd safelen(SAFELEN)" for i in m:n-1
        b[i+1] = b[i-m+1] - 1.0f0
    end
end

function work_ref(b, n, m)
    for i in m:n-1
        b[i+1] = b[i-m+1] - 1.0f0
    end
end

function check(a, b)
    for i in 0:N-1
        @test !(a[i+1] - b[i+1] > EPS || b[i+1] - a[i+1] > EPS)
    end
end

function main()
    b, b_ref = Vector{Float64}(undef, N), Vector{Float64}(undef, N)

    init(b, b_ref, N)

    work(b, N, M)
    work(b_ref, N, M)

    check(b, b_ref)
end

main()
