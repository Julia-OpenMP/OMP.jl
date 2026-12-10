# Translated to Julia from libgomp/testsuite/libgomp.c/scan-12.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

r::Int = 0
const a = zeros(Int, 1024)
const b = zeros(Int, 1024)

@pragma "omp declare reduction(foo : Int) combiner(omp_out += omp_in) initializer(omp_priv = 0)"

function foo(a, b)
    global r
    @pragma "omp for simd reduction(inscan, foo: r) simdlen(1)" for i in 0:1023
        r += a[i+1]
        @pragma "omp scan inclusive(r)"
        b[i+1] = r
    end
end

function bar()
    s = 0
    @pragma "omp parallel" begin
        @pragma "omp for simd reduction(inscan, foo: s)" for i in 0:1023
            s += 2 * a[i+1]
            @pragma "omp scan inclusive(s)"
            b[i+1] = s
        end
    end
    return s
end

function baz(a, b)
    global r
    @pragma "omp parallel for simd reduction(inscan, foo: r)" for i in 0:1023
        r += a[i+1]
        @pragma "omp scan inclusive(r)"
        b[i+1] = r
    end
end

function qux()
    s = 0
    @pragma "omp parallel for simd if(simd: 0) reduction(inscan, foo: s)" for i in 0:1023
        s += 2 * a[i+1]
        @pragma "omp scan inclusive(s)"
        b[i+1] = s
    end
    return s
end

function main()
    global r
    s = 0
    for i in 0:1023
        a[i+1] = i
        b[i+1] = -1
    end
    @pragma "omp parallel" foo(a, b)
    @test r == 1024 * 1023 ÷ 2
    for i in 0:1023
        s += i
        @test b[i+1] == s
        b[i+1] = 25
    end
    @test bar() == 1024 * 1023
    s = 0
    for i in 0:1023
        s += 2 * i
        @test b[i+1] == s
        b[i+1] = -1
    end
    r = 0
    baz(a, b)
    @test r == 1024 * 1023 ÷ 2
    s = 0
    for i in 0:1023
        s += i
        @test b[i+1] == s
        b[i+1] = -25
    end
    @test qux() == 1024 * 1023
    s = 0
    for i in 0:1023
        s += 2 * i
        @test b[i+1] == s
    end
    return 0
end

main()
