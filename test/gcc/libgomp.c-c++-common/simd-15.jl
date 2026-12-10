# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/simd-15.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# foo(&b, &i, &j, x): no pointers to locals in Julia, foo returns the new *b
foo(b, i, j, x) = b + x + (i - i) + (j - j)

function main()
    c = 0
    i = 4; j = 4; b = 7
    # Julia's loop variables end at the last value of their range (C: past the end)
    @pragma "omp simd linear(b: 2) reduction(+: c)" for outer i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, j, 2)
    end
    @test c == 0 && i == 63 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp simd linear(b: 3) reduction(+: c)" for outer i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, j, 3)
    end
    @test c == 0 && i == 60 && b == 7 + 16 * 3
    i = 4; j = 4; b = 7
    @pragma "omp simd linear(i) linear(b: 2) reduction(+: c)" for outer i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, j, 2)
    end
    @test c == 0 && i == 63 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp simd linear(i: 4) linear(b: 3) reduction(+: c)" for outer i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, j, 3)
    end
    @test c == 0 && i == 60 && b == 7 + 16 * 3
    i = 4; j = 4; b = 7
    @pragma "omp simd collapse(2) linear(b: 2) reduction(+: c)" for outer i in 0:7
        for outer j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && i == 7 && j == 7 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp simd collapse(2) lastprivate(i, j) linear(b: 2) reduction(+: c)" for outer i in 0:7
        for outer j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && i == 7 && j == 7 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(b: 2) reduction(+: c)" for outer i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, j, 2)
    end
    @test c == 0 && i == 63 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(b: 3) reduction(+: c)" for outer i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, j, 3)
    end
    @test c == 0 && i == 60 && b == 7 + 16 * 3
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(i) linear(b: 2) reduction(+: c)" for outer i in 0:63
        c = c + (b != 7 + 2 * i)
        b = foo(b, i, j, 2)
    end
    @test c == 0 && i == 63 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd schedule(static, 4) linear(i: 4) linear(b: 3) reduction(+: c)" for outer i in 0:4:63
        c = c + (b != 7 + i ÷ 4 * 3)
        b = foo(b, i, j, 3)
    end
    @test c == 0 && i == 60 && b == 7 + 16 * 3
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd lastprivate(i, j) collapse(2) schedule(static, 4) linear(b: 2) reduction(+: c)" for outer i in 0:7
        for outer j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && i == 7 && j == 7 && b == 7 + 64 * 2
    i = 4; j = 4; b = 7
    @pragma "omp parallel for simd collapse(2) schedule(static, 4) linear(b: 2) reduction(+: c)" for outer i in 0:7
        for outer j in 0:7
            c = c + (b != 7 + 2 * j + 2 * 8 * i)
            b = foo(b, i, j, 2)
        end
    end
    @test c == 0 && i == 7 && j == 7 && b == 7 + 64 * 2
end

main()
