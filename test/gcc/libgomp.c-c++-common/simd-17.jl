# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/simd-17.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# foo(&b, &i, &j, x): no pointers to locals in Julia, foo returns the new *b
foo(b, i, j, x) = b + x + (i - i) + (j - j)

function main()
    c = 0
    b = 7
    @pragma "omp simd linear(b: 2) reduction(+: c)" for i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, i, 2)
    end
    @test c == 0 && b == 7 + 64 * 2
    b = 7
    @pragma "omp simd linear(b: 3) reduction(+: c)" for i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, i, 3)
    end
    @test c == 0 && b == 7 + 16 * 3
    b = 7
    @pragma "omp simd collapse(2) linear(b: 2) reduction(+: c)" for i in 0:7
        for j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && b == 7 + 64 * 2
    b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(b: 2) reduction(+: c)" for i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, i, 2)
    end
    @test c == 0 && b == 7 + 64 * 2
    b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(b: 3) reduction(+: c)" for i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, i, 3)
    end
    @test c == 0 && b == 7 + 16 * 3
    b = 7
    @pragma "omp parallel for simd collapse(2) schedule(static, 4) linear(b: 2) reduction(+: c)" for i in 0:7
        for j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && b == 7 + 64 * 2
end

main()
