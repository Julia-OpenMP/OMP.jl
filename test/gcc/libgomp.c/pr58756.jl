# Translated to Julia from libgomp/testsuite/libgomp.c/pr58756.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/58756
using OMP, Test

const d = zeros(Cint, 32 * 32)

function foo(a, b)
    c = 0
    @pragma "omp parallel for reduction(+: c)" for j in 0:32:a-1
        @pragma "omp simd reduction(+: c) safelen(1)" for l in 0:b-1
            c += d[j+l+1]
        end
    end
    return c
end

function bar(a)
    c = 0
    @pragma "omp parallel for simd reduction(+: c) safelen(1)" for j in 0:a-1
        c += d[j+1]
    end
    return c
end

function baz(a)
    c = 0
    @pragma "omp simd reduction(+: c) safelen(1)" for j in 0:a-1
        c += d[j+1]
    end
    return c
end

function main()
    for i in 0:32*32-1
        d[i+1] = (i & 31)
    end
    @test foo(32 * 32, 32) == (31 * 32 ÷ 2) * 32
    @test bar(32 * 32) == (31 * 32 ÷ 2) * 32
    @test baz(32 * 32) == (31 * 32 ÷ 2) * 32
    return 0
end

main()
