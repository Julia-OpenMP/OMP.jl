# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr106449-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Based on pr106449.c - but using 'for' instead of 'simd'.
# Cf. PR middle-end/106449 (for pr106449.c) and PR middle-end/106467.
using OMP, Test

# int *p, *q: indices into a[1024]; int **r, **r2: indices into b, c

function foo()
    b = Vector{Int}(undef, 65536)
    c = Vector{Int}(undef, 65536)
    r = 0
    r2 = 0
    @pragma "omp for collapse(2)" for p in 0:512-1
        for q in p+64:p+128-1
            b[r+1] = p
            r += 1
            c[r2+1] = q
            r2 += 1
        end
    end
    for i in 0:32767
        @test b[i+1] == i ÷ 64 && c[i+1] == (i ÷ 64) + 64 + (i % 64)
    end
end

function bar(n, m)
    b = Vector{Int}(undef, 32768)
    c = Vector{Int}(undef, 32768)
    r = 0
    r2 = 0
    @pragma "omp for collapse(2)" for p in 0:512-1
        for q in p+n:p+m-1
            b[r+1] = p
            r += 1
            c[r2+1] = q
            r2 += 1
        end
    end
    for i in 0:32767
        @test b[i+1] == i ÷ 64 && c[i+1] == (i ÷ 64) + 64 + (i % 64)
    end
end

function baz(n, m)
    b = Vector{Int}(undef, 8192)
    c = Vector{Int}(undef, 8192)
    r = 0
    r2 = 0
    @pragma "omp for collapse(2)" for p in 0:4:512-1
        for q in p+n:2:p+m-1
            b[r+1] = p
            r += 1
            c[r2+1] = q
            r2 += 1
        end
    end
    for i in 0:4095
        @test b[i+1] == (i ÷ 32) * 4 && c[i+1] == (i ÷ 32) * 4 + 64 + (i % 32) * 2
    end
end

function main()
    foo()
    bar(64, 128)
    baz(64, 128)
end

main()
