# Translated to Julia from libgomp/testsuite/libgomp.c/simd-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const a = [1; zeros(Int, 1023)]
const b = [1; zeros(Int, 1023)]
const c = [0x01; zeros(UInt8, 1023)]
k::Int = 0
m::Int = 0
u::UInt = 0
u2::UInt = 0
u3::UInt = 0

function foo(p)
    global k, u, u2, u3
    s, s2 = 0, 0
    local t, t2
    @pragma "omp simd aligned(a, b, p: 32) linear(k: m + 1) reduction(+: s) lastprivate(t2)" for i in 0:511
        a[i+1] *= p[i+1]
        t2 = k + p[i+1]
        k += m + 1
        s += p[i+1] + k
        c[i+1] += 0x01
    end
    @pragma "omp simd aligned(a, b, p: 32) linear(k: m + 1) reduction(+: s2) lastprivate(t, u, u2, u3)" for i in 512:1023
        a[i+1] *= p[i+1]
        k += m + 1
        t = k + p[i+1]
        # values instead of addresses (&k, &s2, &t): no address of a variable in Julia
        u = k % UInt
        u2 = s2 % UInt
        u3 = t % UInt
        s2 += t
        c[i+1] += 0x01
    end
    return s + s2 + t + t2
end

function bar(p, n, o)
    global k, u, u2, u3
    s, s2 = 0, 0
    local t, t2
    @pragma "omp simd aligned(a, b, p: 32) linear(k: m + 1) reduction(+: s) lastprivate(t2)" for i in 0:n-1
        a[i+1] *= p[i+1]
        t2 = k + p[i+1]
        k += m + 1
        s += p[i+1] + k
        c[i+1] += 0x01
    end
    @pragma "omp simd aligned(a, b, p: 32) linear(k: m + 1) reduction(+: s2) lastprivate(t, u, u2, u3)" for i in n:o-1
        a[i+1] *= p[i+1]
        k += m + 1
        t = k + p[i+1]
        # values instead of addresses (&k, &s2, &t): no address of a variable in Julia
        u = k % UInt
        u2 = s2 % UInt
        u3 = t % UInt
        s2 += t
        c[i+1] += 0x01
    end
    return s + s2 + t + t2
end

function main()
    global k, m
    k = 4
    m = 2
    for i in 0:1023
        a[i+1] = i - 512
        b[i+1] = (i - 51) % 39
        c[i+1] = i % UInt8
    end
    s = foo(b)
    for i in 0:1023
        @test b[i+1] == (i - 51) % 39 && a[i+1] == (i - 512) * b[i+1] && c[i+1] == (i + 1) % UInt8
        a[i+1] = i - 512
    end
    @test k == 4 + 3 * 1024 && s == 1596127 + (4 + 3 * 511 + b[512]) + (4 + 3 * 1024 + b[1024])
    k = 4
    s = bar(b, 512, 1024)
    for i in 0:1023
        @test b[i+1] == (i - 51) % 39 && a[i+1] == (i - 512) * b[i+1] && c[i+1] == (i + 2) % UInt8
        a[i+1] = i - 512
    end
    @test k == 4 + 3 * 1024 && s == 1596127 + (4 + 3 * 511 + b[512]) + (4 + 3 * 1024 + b[1024])
    k = 4
    s = bar(b, 511, 1021)
    for i in 0:1020
        @test b[i+1] == (i - 51) % 39 && a[i+1] == (i - 512) * b[i+1] && c[i+1] == (i + 3) % UInt8
        a[i+1] = i - 512
    end
    for i in 1021:1023
        @test b[i+1] == (i - 51) % 39 && a[i+1] == i - 512 && c[i+1] == (i + 2) % UInt8
    end
    @test k == 4 + 3 * 1021 && s == 1586803 + (4 + 3 * 510 + b[511]) + (4 + 3 * 1021 + b[1021])
    return 0
end

main()
