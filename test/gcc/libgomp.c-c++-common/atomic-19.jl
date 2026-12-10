# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/atomic-19.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

x::Cint = 6
w::Cint = 0
const y = Ref{Cint}(0)

function foo()
    @test w == 0
    return y
end

function main()
    global x, w
    local v::Cint
    local r
    @pragma "omp atomic compare" x = x > 8 ? 8 : x
    @pragma "omp atomic read" v = x
    @test v == 6
    @pragma "omp atomic compare" x = x > 4 ? 4 : x
    @pragma "omp atomic read" v = x
    @test v == 4
    @pragma "omp atomic compare capture" v = (x = x < 8 ? 8 : x)
    @test v == 8
    @pragma "omp atomic read" v = x
    @test v == 8
    @pragma "omp atomic capture compare" begin v = x; x = x < 12 ? 12 : x end
    @test v == 8
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic capture compare" begin v = x; x = x < 4 ? 4 : x end
    @test v == 12
    @pragma "omp atomic read" v = x
    @test v == 12
    # C writes -32, which compares as unsigned (> 12U): Julia compares values
    @pragma "omp atomic write" x = typemax(Cint)
    @pragma "omp atomic capture compare seq_cst fail(relaxed)" begin x = Cuint(12) < x ? Cuint(12) : x; v = x end
    @test v == 12
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic compare" x = x == 12 ? 16 : x
    @pragma "omp atomic read" v = x
    @test v == 16
    r = 57
    @pragma "omp atomic compare capture" v = (x = x == 15 ? r + 7 : x)
    @test v == 16
    @pragma "omp atomic read" v = x
    @test v == 16
    @pragma "omp atomic capture, update, compare seq_cst fail(acquire)" begin v = x; x = x == Culonglong(73) - r ? Clonglong(12) : x end
    @test v == 16
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic update, compare, capture" begin x = x == Clonglong(69) - r ? Cuchar(6) : x; v = x end
    @test v == 6
    @pragma "omp atomic read" v = x
    @test v == 6
    @pragma "omp atomic compare" if x > 8; x = 8; end
    @pragma "omp atomic read" v = x
    @test v == 6
    @pragma "omp atomic compare" if x > 4; x = 4; end
    @pragma "omp atomic read" v = x
    @test v == 4
    @pragma "omp atomic compare capture" begin if x < 8; x = 8; end; v = x end
    @test v == 8
    @pragma "omp atomic read" v = x
    @test v == 8
    @pragma "omp atomic capture compare" begin v = x; if x < 12; x = 12; end end
    @test v == 8
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic capture compare" begin v = x; if x < 4; x = 4; end end
    @test v == 12
    @pragma "omp atomic read" v = x
    @test v == 12
    # C writes -32, which compares as unsigned (> 12U): Julia compares values
    @pragma "omp atomic write" x = typemax(Cint)
    @pragma "omp atomic capture compare seq_cst fail(relaxed)" begin if Cuint(12) < x; x = Cuint(12); end; v = x end
    @test v == 12
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic compare" if x == 12; x = 16; end
    @pragma "omp atomic read" v = x
    @test v == 16
    r = 57
    @pragma "omp atomic compare capture" begin if x == 15; x = r + 7; end; v = x end
    @test v == 16
    @pragma "omp atomic read" v = x
    @test v == 16
    @pragma "omp atomic capture, update, compare seq_cst fail(acquire)" begin v = x; if x == Culonglong(73) - r; x = Clonglong(12); end end
    @test v == 16
    @pragma "omp atomic read" v = x
    @test v == 12
    @pragma "omp atomic update, compare, capture" begin if x == Clonglong(69) - r; x = Cuchar(6); end; v = x end
    @test v == 6
    @pragma "omp atomic read" v = x
    @test v == 6
    v = 24
    @pragma "omp atomic compare capture" if x == 12; x = 16; else v = x; end
    @test v == 6
    v = 32
    @pragma "omp atomic read" v = x
    @test v == 6
    v = 147
    @pragma "omp atomic capture compare" if x == 6; x = 57; else v = x; end
    @test v == 147
    @pragma "omp atomic read" v = x
    @test v == 57
    @pragma "omp atomic update, capture, compare, weak, seq_cst, fail(relaxed)" begin r = x == 137; if r; x = 174; end end
    @test !r
    @pragma "omp atomic read" v = x
    @test v == 57
    @pragma "omp atomic compare capture fail(relaxed)" begin r = x == 57; if r; x = 6; end end
    @test r == 1
    @pragma "omp atomic read" v = x
    @test v == 6
    v = -5
    @pragma "omp atomic capture compare" begin r = x == 17; if r; x = 25; else v = x; end end
    @test !r && v == 6
    @pragma "omp atomic read" v = x
    @test v == 6
    v = 15
    @pragma "omp atomic capture compare" begin r = x == 6; if r; x = 23; else v = x; end end
    @test r == 1 && v == 15
    @pragma "omp atomic read" v = x
    @test v == 23
    w = 1
    @pragma "omp atomic compare capture" if x == 23; x = 57; else foo()[] = x; end
    @pragma "omp atomic read" v = x
    @test v == 57
    @pragma "omp atomic capture update compare" begin r = x == 57; if r; x = 23; else foo()[] = x; end end
    @test r == 1
    @pragma "omp atomic read" v = x
    @test v == 23
    w = 0
    @pragma "omp atomic compare capture" if x == 24; x = 57; else foo()[] = x; end
    @test y[] == 23
    @pragma "omp atomic read" v = x
    @test v == 23
    y[] = -5
    @pragma "omp atomic capture update compare" begin
        r = x == 57
        if r
            x = 27
        else
            foo()[] = x
        end
    end
    @test !r && y[] == 23
    @pragma "omp atomic read" v = x
    @test v == 23
end

main()
