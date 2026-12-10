# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-11.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

x::Cint = 6
y::Float32 = 0

function main()
    global x, y
    local v::Cint, f::Float32
    @pragma "omp atomic read" v = x
    @test v == 6
    @pragma "omp atomic write" x = 17
    @pragma "omp atomic read" v = x
    @test v == 17
    @pragma "omp atomic update" x += 1
    @pragma "omp atomic read" v = x
    @test v == 18
    @pragma "omp atomic capture" begin v = x; x += 1 end
    @test v == 18
    @pragma "omp atomic read" v = x
    @test v == 19
    @pragma "omp atomic capture" v = (x += 1)
    @test v == 20
    @pragma "omp atomic read" v = x
    @test v == 20
    @pragma "omp atomic capture" begin v = x; x *= 3 end
    @test v == 20
    @pragma "omp atomic read" v = x
    @test v == 60
    @pragma "omp atomic capture" begin
        x |= 2
        v = x
    end
    @test v == 62
    @pragma "omp atomic read" v = x
    @test v == 62
    @pragma "omp atomic capture" begin v = x; x += 1 end
    @test v == 62
    @pragma "omp atomic capture" begin v = x; x += 1 end
    @test v == 63
    @pragma "omp atomic capture" begin
        x += 1
        v = x
    end
    @test v == 65
    @pragma "omp atomic capture" begin x += 1; v = x end
    @test v == 66
    @pragma "omp atomic read" v = x
    @test v == 66
    @pragma "omp atomic capture" begin v = x; x -= 1 end
    @test v == 66
    @pragma "omp atomic capture" begin v = x; x -= 1 end
    @test v == 65
    @pragma "omp atomic capture" begin
        x -= 1
        v = x
    end
    @test v == 63
    @pragma "omp atomic capture" begin x -= 1; v = x end
    @test v == 62
    @pragma "omp atomic read" v = x
    @test v == 62
    @pragma "omp atomic write" y = 17.5f0
    @pragma "omp atomic read" f = y
    @test f == 17.5
    @pragma "omp atomic update" y *= 2.0f0
    @pragma "omp atomic read" f = y
    @test y == 35.0
    @pragma "omp atomic capture" f = (y *= 2.0f0)
    @test f == 70.0
    @pragma "omp atomic capture" begin f = y; y += 1 end
    @test f == 70.0
    @pragma "omp atomic read" f = y
    @test f == 71.0
    @pragma "omp atomic capture" f = (y -= 1)
    @test f == 70.0
    @pragma "omp atomic read" f = y
    @test f == 70.0
    @pragma "omp atomic capture" begin f = y; y /= 2.0f0 end
    @test f == 70.0
    @pragma "omp atomic read" f = y
    @test f == 35.0
    @pragma "omp atomic capture" begin y /= 2.0f0; f = y end
    @test f == 17.5
    @pragma "omp atomic read" f = y
    @test f == 17.5
    return 0
end

main()
