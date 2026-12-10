# Translated to Julia from libgomp/testsuite/libgomp.c/simd-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const a = [1; zeros(Int, 1023)]
const b = [1; zeros(Int, 1023)]
k::Int = 0
m::Int = 0
struct U
    u::Int
end
struct V
    v::Int
end

function foo(p)
    global k
    s = 0
    local u, v
    @pragma "omp simd aligned(a, p: 32) linear(k: m + 1) reduction(+: s) lastprivate(u, v)" for i in 0:1023
        a[i+1] *= p[i+1]
        u = U(p[i+1] + k)
        k += m + 1
        v = V(p[i+1] + k)
        s += p[i+1] + k
    end
    @test u.u == 36 + 4 + 3 * 1023 && v.v == 36 + 4 + 3 * 1024
    return s
end

function main()
    global k, m
    k = 4
    m = 2
    for i in 0:1023
        a[i+1] = i - 512
        b[i+1] = (i - 51) % 39
    end
    s = foo(b)
    for i in 0:1023
        @test b[i+1] == (i - 51) % 39 && a[i+1] == (i - 512) * b[i+1]
    end
    @test k == 4 + 3 * 1024 && s == 1596127
    return 0
end

main()
