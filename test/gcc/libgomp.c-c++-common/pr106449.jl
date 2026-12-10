# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr106449.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/106449
using OMP, Test

# int *p, *q: indices into a[1024]; int **r: index into b

function foo()
    b = Vector{Int}(undef, 65536)
    r = 0
    @pragma "omp simd collapse(2) linear(r: 2)" for p in 0:512-1
        for q in p+64:p+128-1
            b[r+1] = p
            r += 1
            b[r+1] = q
            r += 1
        end
    end
    for i in 0:32767
        @test b[2*i+1] == i ÷ 64 && b[2*i+1+1] == (i ÷ 64) + 64 + (i % 64)
    end
end

function bar(n, m)
    b = Vector{Int}(undef, 65536)
    r = 0
    @pragma "omp parallel for simd collapse(2) linear(r: 2)" for p in 0:512-1
        for q in p+n:p+m-1
            b[r+1] = p
            r += 1
            b[r+1] = q
            r += 1
        end
    end
    for i in 0:32767
        @test b[2*i+1] == i ÷ 64 && b[2*i+1+1] == (i ÷ 64) + 64 + (i % 64)
    end
end

function baz(n, m)
    b = Vector{Int}(undef, 8192)
    r = 0
    @pragma "omp parallel for simd collapse(2) linear(r: 2)" for p in 0:4:512-1
        for q in p+n:2:p+m-1
            b[r+1] = p
            r += 1
            b[r+1] = q
            r += 1
        end
    end
    for i in 0:4095
        @test b[2*i+1] == (i ÷ 32) * 4 && b[2*i+1+1] == (i ÷ 32) * 4 + 64 + (i % 32) * 2
    end
end

function main()
    foo()
    bar(64, 128)
    baz(64, 128)
end

main()
