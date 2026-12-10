# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 128
const M = 16
const EPS = 0.0000000000000001
const SAFELEN = 16

function init(a, b, n)
    s = -1
    for i in 0:n-1
        for j in 0:n-1
            a[i+1, j+1] = i * j * s
            b[i+1, j+1] = i + j + s
            s = -s
        end
    end
end

function work(a, b, c, n)
    tmp = 0.0
    @pragma "omp for simd collapse(2) private(tmp)" for i in 0:n-1
        for j in 0:n-1
            tmp = a[i+1, j+1] + b[i+1, j+1]
            c[i+1, j+1] = tmp
        end
    end
end

function work_ref(a, b, c, n)
    for i in 0:n-1
        for j in 0:n-1
            tmp = a[i+1, j+1] + b[i+1, j+1]
            c[i+1, j+1] = tmp
        end
    end
end

function check(a, b)
    for i in 0:N-1
        for j in 0:N-1
            @test !(a[i+1, j+1] - b[i+1, j+1] > EPS || b[i+1, j+1] - a[i+1, j+1] > EPS)
        end
    end
end

function main()
    a, b = Matrix{Float64}(undef, N, N), Matrix{Float64}(undef, N, N)
    c, c_ref = Matrix{Float64}(undef, N, N), Matrix{Float64}(undef, N, N)

    init(a, b, N)

    work(a, b, c, N)
    work_ref(a, b, c_ref, N)

    check(c, c_ref)
end

main()
