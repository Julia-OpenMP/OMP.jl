# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-12.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

v::Bool = false
x1::Bool = false
x2::Bool = false
x3::Bool = false
x4::Bool = false
x5::Bool = false
x6::Bool = false

function foo()
    global v, x1, x2, x3, x4, x5, x6
    @pragma "omp atomic capture" v = (x1 += 1)
    @test v
    @pragma "omp atomic capture" begin v = x2; x2 += 1 end
    @test !v
    @pragma "omp atomic capture" v = (x3 -= 1)
    @test !v
    @pragma "omp atomic capture" begin v = x4; x4 -= 1 end
    @test v
    @pragma "omp atomic capture" begin v = x5; x5 |= 1 end
    @test !v
    @pragma "omp atomic capture" begin x6 |= 1; v = x6 end
    @test v
end

function bar()
    global v, x1, x2, x3, x4
    @pragma "omp atomic write" x1 = 0
    @pragma "omp atomic write" x2 = 0
    @pragma "omp atomic write" x3 = 1
    @pragma "omp atomic write" x4 = 1
    @pragma "omp atomic capture" begin x1 += 1; v = x1 end
    @test v
    @pragma "omp atomic capture" begin v = x2; x2 += 1 end
    @test !v
    @pragma "omp atomic capture" begin x3 -= 1; v = x3 end
    @test !v
    @pragma "omp atomic capture" begin v = x4; x4 -= 1 end
    @test v
    @pragma "omp atomic write" x1 = 0
    @pragma "omp atomic write" x2 = 0
    @pragma "omp atomic write" x3 = 1
    @pragma "omp atomic write" x4 = 1
    @pragma "omp atomic capture" begin x1 += 1; v = x1 end
    @test v
    @pragma "omp atomic capture" begin v = x2; x2 += 1 end
    @test !v
    @pragma "omp atomic capture" begin x3 -= 1; v = x3 end
    @test !v
    @pragma "omp atomic capture" begin v = x4; x4 -= 1 end
    @test v
end

function main()
    global x3, x4
    @pragma "omp atomic write" x3 = 1
    @pragma "omp atomic write" x4 = 1
    foo()
    bar()
    return 0
end

main()
