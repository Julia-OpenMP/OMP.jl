# Translated to Julia from libgomp/testsuite/libgomp.c/scan-18.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

r::Int = 0
r2::UInt16 = 0
r3::UInt8 = 0
const a = zeros(Int, 1024)
const b = zeros(Int, 1024)
const b2 = zeros(UInt16, 1024)
const b3 = zeros(UInt8, 1024)

function foo(a, b, b2, b3)
    global r, r2, r3
    @pragma "omp for simd reduction(inscan, +: r, r2, r3)" for i in 0:1023
        begin
            b[i+1] = r
            b2[i+1] = r2
            b3[i+1] = r3
        end
        @pragma "omp scan exclusive(r, r2, r3)"
        begin
            r += a[i+1]
            r2 += a[i+1] % UInt16
            r3 += a[i+1] % UInt8
        end
    end
end

function bar(s2p, s3p)
    s = 0
    s2 = UInt16(0)
    s3 = UInt8(0)
    @pragma "omp parallel" begin
        @pragma "omp for simd reduction(inscan, +: s, s2, s3)" for i in 0:1023
            begin
                b[i+1] = s
                b2[i+1] = s2
                b3[i+1] = s3
            end
            @pragma "omp scan exclusive(s, s2, s3)"
            begin
                s += 2 * a[i+1]
                s2 += (2 * a[i+1]) % UInt16
                s3 += (2 * a[i+1]) % UInt8
            end
        end
    end
    s2p[] = s2
    s3p[] = s3
    return s
end

function baz(a, b, b2, b3)
    global r, r2, r3
    @pragma "omp parallel for simd reduction(inscan, +: r, r2, r3) if(simd: 0)" for i in 0:1023
        begin
            b[i+1] = r
            b2[i+1] = r2
            b3[i+1] = r3
        end
        @pragma "omp scan exclusive(r, r2, r3)"
        begin
            r += a[i+1]
            r2 += a[i+1] % UInt16
            r3 += a[i+1] % UInt8
        end
    end
end

function qux(s2p, s3p)
    s = 0
    s2 = UInt16(0)
    s3 = UInt8(0)
    @pragma "omp parallel for simd simdlen(1) reduction(inscan, +: s, s2, s3)" for i in 0:1023
        begin
            b[i+1] = s
            b2[i+1] = s2
            b3[i+1] = s3
        end
        @pragma "omp scan exclusive(s, s2, s3)"
        begin
            s += 2 * a[i+1]
            s2 += (2 * a[i+1]) % UInt16
            s3 += (2 * a[i+1]) % UInt8
        end
    end
    s2p[] = s2
    s3p[] = s3
    return s
end

function main()
    global r, r2, r3
    s = 0
    s2 = Ref{UInt16}()
    s3 = Ref{UInt8}()
    for i in 0:1023
        a[i+1] = i
        b[i+1] = -1
        b2[i+1] = -1 % UInt16
        b3[i+1] = -1 % UInt8
    end
    @pragma "omp parallel" foo(a, b, b2, b3)
    @test r == 1024 * 1023 ÷ 2 && r2 == r % UInt16 && r3 == r % UInt8
    for i in 0:1023
        @test b[i+1] == s && b2[i+1] == s % UInt16 && b3[i+1] == s % UInt8
        b[i+1] = 25
        b2[i+1] = 24
        b3[i+1] = 26
        s += i
    end
    @test bar(s2, s3) == 1024 * 1023
    @test s2[] == (1024 * 1023) % UInt16 && s3[] == (1024 * 1023) % UInt8
    s = 0
    for i in 0:1023
        @test b[i+1] == s && b2[i+1] == s % UInt16 && b3[i+1] == s % UInt8
        b[i+1] = -1
        b2[i+1] = -1 % UInt16
        b3[i+1] = -1 % UInt8
        s += 2 * i
    end
    r = 0
    r2 = 0
    r3 = 0
    baz(a, b, b2, b3)
    @test r == 1024 * 1023 ÷ 2 && r2 == r % UInt16 && r3 == r % UInt8
    s = 0
    for i in 0:1023
        @test b[i+1] == s && b2[i+1] == s % UInt16 && b3[i+1] == s % UInt8
        b[i+1] = 25
        b2[i+1] = 24
        b3[i+1] = 26
        s += i
    end
    s2[] = 0
    s3[] = 0
    @test qux(s2, s3) == 1024 * 1023
    @test s2[] == (1024 * 1023) % UInt16 && s3[] == (1024 * 1023) % UInt8
    s = 0
    for i in 0:1023
        @test b[i+1] == s && b2[i+1] == s % UInt16 && b3[i+1] == s % UInt8
        s += 2 * i
    end
    return 0
end

main()
