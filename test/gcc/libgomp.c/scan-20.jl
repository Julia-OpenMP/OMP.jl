# Translated to Julia from libgomp/testsuite/libgomp.c/scan-20.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

r::Int = 0
const a = zeros(Int, 1024)
const b = zeros(Int, 1024)
x::Int = 0
y::Int = 0
z::Int = 0

function foo(a, b)
    global r, y, z
    @pragma "omp for simd reduction(inscan, +: r) lastprivate(conditional: z) firstprivate(x) private(y) simdlen(1)" for i in 0:1023
        begin
            b[i+1] = r
            if (i & 1) == 0 && i < 937
                z = r
            end
        end
        @pragma "omp scan exclusive(r)"
        begin
            y = a[i+1]
            r += y + x + 12
        end
    end
end

function bar()
    global y, z
    s = 0
    @pragma "omp parallel" begin
        @pragma "omp for simd reduction(inscan, +: s) firstprivate(x) private(y) lastprivate(z) if(0)" for i in 0:1023
            begin
                y = s
                b[i+1] = y + x + 12
            end
            @pragma "omp scan exclusive(s)"
            begin
                y = 2 * a[i+1]
                s += y
                z = y
            end
        end
    end
    return s
end

function baz(a, b)
    global r, x
    @pragma "omp parallel for simd reduction(inscan, +: r) firstprivate(x) lastprivate(x)" for i in 0:1023
        b[i+1] = r
        @pragma "omp scan exclusive(r)"
        begin
            r += a[i+1]
            if i == 1023
                x = 29
            end
        end
    end
end

function qux()
    global x, y
    s = 0
    @pragma "omp parallel for simd reduction(inscan, +: s) lastprivate(conditional: x, y)" for i in 0:1023
        begin
            b[i+1] = s
            if (a[i+1] & 1) == 0 && i < 829
                y = a[i+1]
            end
        end
        @pragma "omp scan exclusive(s)"
        begin
            s += 2 * a[i+1]
            if (a[i+1] & 1) == 1 && i < 825
                x = a[i+1]
            end
        end
    end
    return s
end

function main()
    global r, x
    s = 0
    x = -12
    for i in 0:1023
        a[i+1] = i
        b[i+1] = -1
    end
    @pragma "omp parallel" foo(a, b)
    @test r == 1024 * 1023 ÷ 2 && x == -12 && z == b[937]
    for i in 0:1023
        @test b[i+1] == s
        b[i+1] = 25
        s += i
    end
    @test bar() == 1024 * 1023 && x == -12 && z == 2 * 1023
    s = 0
    for i in 0:1023
        @test b[i+1] == s
        b[i+1] = -1
        s += 2 * i
    end
    r = 0
    baz(a, b)
    @test r == 1024 * 1023 ÷ 2 && x == 29
    s = 0
    for i in 0:1023
        @test b[i+1] == s
        b[i+1] = -25
        s += i
    end
    @test qux() == 1024 * 1023 && x == 823 && y == 828
    s = 0
    for i in 0:1023
        @test b[i+1] == s
        s += 2 * i
    end
    return 0
end

main()
