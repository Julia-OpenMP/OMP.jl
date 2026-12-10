# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-17.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

x::Cint = 6

function main()
    global x
    local v::Cint
    l = 2
    s = 1
    @pragma "omp atomic seq_cst" x = -3 + x
    @pragma "omp atomic read seq_cst" v = x
    @test v == 3
    @pragma "omp atomic seq_cst update" x = 3 * 2 * 1 + x
    @pragma "omp atomic read, seq_cst" v = x
    @test v == 9
    @pragma "omp atomic seq_cst, capture" v = x = x | 16
    @test v == 25
    @pragma "omp atomic capture seq_cst" v = x = x + 14 * 2 ÷ 4
    @test v == 32
    @pragma "omp atomic seq_cst capture" v = x = 5 | x
    @test v == 37
    @pragma "omp atomic capture, seq_cst" v = x = 40 + 12 - 2 - 7 - x
    @test v == 6
    @pragma "omp atomic seq_cst read" v = x
    @test v == 6
    @pragma "omp atomic capture seq_cst" begin v = x; x = 3 + x end
    @test v == 6
    @pragma "omp atomic seq_cst capture" begin v = x; x = -1 * -1 * -1 * -1 - x end
    @test v == 9
    @pragma "omp atomic read seq_cst" v = x
    @test v == -8
    @pragma "omp atomic capture, seq_cst" begin x = 2 * 2 - x; v = x end
    @test v == 12
    @pragma "omp atomic seq_cst capture" begin x = 7 & x; v = x end
    @test v == 4
    @pragma "omp atomic capture seq_cst" begin v = x; x = 6 end
    @test v == 4
    @pragma "omp atomic read, seq_cst" v = x
    @test v == 6
    @pragma "omp atomic capture seq_cst" begin v = x; x = 7 * 8 + 23 end
    @test v == 6
    @pragma "omp atomic seq_cst, read" v = x
    @test v == 79
    @pragma "omp atomic capture , seq_cst" begin v = x; x = 23 + 6 * 4 end
    @test v == 79
    @pragma "omp atomic read seq_cst" v = x
    @test v == 47
    @pragma "omp atomic seq_cst capture" begin v = x; x = l != 0 ? 17 : 12 end
    @test v == 47
    @pragma "omp atomic capture seq_cst" begin v = x; x = l = ((s += 1) - 1) + 3 end
    @test v == 17 && l == 4 && s == 2
    @pragma "omp atomic read seq_cst" v = x
    @test v == 4
    return 0
end

main()
