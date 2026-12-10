# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/atomic-20.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

x::Float32 = 6.0f0

function main()
    global x
    local v::Float32
    local r
    @pragma "omp atomic compare" x = x > 8.0f0 ? 8.0f0 : x
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    @pragma "omp atomic compare" x = x > 4.0f0 ? 4.0f0 : x
    @pragma "omp atomic read" v = x
    @test v == 4.0f0
    @pragma "omp atomic compare capture" v = (x = x < 8.0f0 ? 8.0f0 : x)
    @test v == 8.0f0
    @pragma "omp atomic read" v = x
    @test v == 8
    @pragma "omp atomic capture compare" begin v = x; x = x < 12.0f0 ? 12.0f0 : x end
    @test v == 8.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic capture compare" begin v = x; x = x < 4.0f0 ? 4.0f0 : x end
    @test v == 12.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic compare" x = x == 12.0 ? 16.0 : x
    @pragma "omp atomic read" v = x
    @test v == 16.0
    r = 57
    @pragma "omp atomic compare capture" v = (x = x == 15.0f0 ? r + 7.0f0 : x)
    @test v == 16.0f0
    @pragma "omp atomic read" v = x
    @test v == 16.0f0
    @pragma "omp atomic capture, update, compare seq_cst fail(acquire)" begin v = x; x = x == 73.0 - r ? 12.0f0 : x end
    @test v == 16.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic update, compare, capture" begin x = x == 69.0 - r ? 6.0f0 : x; v = x end
    @test v == 6.0f0
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    @pragma "omp atomic compare" if x > 8.0f0; x = 8.0f0; end
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    @pragma "omp atomic compare" if x > 4.0; x = 4.0; end
    @pragma "omp atomic read" v = x
    @test v == 4.0f0
    @pragma "omp atomic compare capture" begin if x < 8.0f0; x = 8.0f0; end; v = x end
    @test v == 8.0f0
    @pragma "omp atomic read" v = x
    @test v == 8.0f0
    @pragma "omp atomic capture compare" begin v = x; if x < 12.0f0; x = 12.0f0; end end
    @test v == 8.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic capture compare" begin v = x; if x < 4.0; x = 4.0; end end
    @test v == 12.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic compare" if x == 12.0f0; x = 16.0; end
    @pragma "omp atomic read" v = x
    @test v == 16.0f0
    r = 57.0
    @pragma "omp atomic compare capture" begin if x == 15.0f0; x = r + 7.0f0; end; v = x end
    @test v == 16.0f0
    @pragma "omp atomic read" v = x
    @test v == 16.0f0
    @pragma "omp atomic capture, update, compare seq_cst fail(acquire)" begin v = x; if x == 73.0 - r; x = 12.0; end end
    @test v == 16.0f0
    @pragma "omp atomic read" v = x
    @test v == 12.0f0
    @pragma "omp atomic update, compare, capture" begin if x == 69.0 - r; x = 6.0; end; v = x end
    @test v == 6.0f0
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    v = 24
    @pragma "omp atomic compare capture" if x == 12.0f0; x = 16.0f0; else v = x; end
    @test v == 6.0f0
    v = 32.0f0
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    v = 147.0f0
    @pragma "omp atomic capture compare" if x == 6.0f0; x = 57.0f0; else v = x; end
    @test v == 147.0f0
    @pragma "omp atomic read" v = x
    @test v == 57.0f0
    @pragma "omp atomic update, capture, compare, weak, seq_cst, fail(relaxed)" begin r = x == 137.0f0; if r; x = 174.0f0; end end
    @test !r
    @pragma "omp atomic read" v = x
    @test v == 57.0f0
    @pragma "omp atomic compare capture fail(relaxed)" begin r = x == 57.0f0; if r; x = 6.0f0; end end
    @test r == 1
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    v = -5.0f0
    @pragma "omp atomic capture compare" begin r = x == 17.0; if r; x = 25.0; else v = x; end end
    @test !r && v == 6.0f0
    @pragma "omp atomic read" v = x
    @test v == 6.0f0
    v = 15.0f0
    @pragma "omp atomic capture compare" begin r = x == 6.0f0; if r; x = 23.0f0; else v = x; end end
    @test r == 1 && v == 15.0f0
    @pragma "omp atomic read" v = x
    @test v == 23.0f0
end

main()
