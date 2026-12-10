# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100
const OFF = 32
const EPS = 0.0000000000000001

function init(a, a_ref, b, c, n, ioff)
    for i in 0:n-1
        a[i+1] = i * i
        a_ref[i+1] = a[i+1]
        b[i+1] = i + i
    end

    s = -1
    for i in 0:n+ioff-1
        c[i+1] = s * 3
        s = -s
    end
end

function star(a, b, c, n, ioff)
    @pragma "omp simd" for i in 0:n-1
        a[i+1] *= b[i+1] * c[i+ioff[]+1]
    end
end

function star_ref(a, b, c, n, ioff)
    for i in 0:n-1
        a[i+1] *= b[i+1] * c[i+ioff[]+1]
    end
end

function check(a, b)
    for i in 0:N-1
        @test !(a[i+1] - b[i+1] > EPS || b[i+1] - a[i+1] > EPS)
    end
end

function main()
    a, a_ref, b, c = Vector{Float64}(undef, N), Vector{Float64}(undef, N),
                     Vector{Float64}(undef, N), Vector{Float64}(undef, N + OFF)
    ioff = OFF

    init(a, a_ref, b, c, N, ioff)

    star(a, b, c, N, Ref(ioff))
    star_ref(a_ref, b, c, N, Ref(ioff))

    check(a, a_ref)
end

main()
