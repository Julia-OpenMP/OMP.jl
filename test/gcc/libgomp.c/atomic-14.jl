# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-14.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const x = Cint[6]
cnt::Int = 0

function foo()
    global cnt
    r = cnt
    cnt += 1
    return r
end

function main()
    local v::Cint
    @pragma "omp atomic update" x[1] = x[1] + 7
    @pragma "omp atomic" x[1] = x[1] + (7 + 6)
    @pragma "omp atomic update" x[1] = x[1] + 2 * 3
    @pragma "omp atomic" x[1] = x[1] * (2 - 1)
    @pragma "omp atomic read" v = x[1]
    @test v == 32
    @pragma "omp atomic write" x[1] = 0
    @pragma "omp atomic capture" begin
        v = x[1]
        x[1] = x[1] | (1 ⊻ 2)
    end
    @test v == 0
    @pragma "omp atomic capture" begin
        v = x[1]
        x[1] = x[1] | 4 | 2
    end
    @test v == 3
    @pragma "omp atomic read" v = x[1]
    @test v == 7
    @pragma "omp atomic capture" begin
        x[1] = x[1] ⊻ 6 & 2
        v = x[1]
    end
    @test v == 5
    @pragma "omp atomic capture" begin x[1] = x[1] - (6 + 4); v = x[1] end
    @test v == -5
    @pragma "omp atomic capture" begin v = x[1]; x[1] = x[1] - (1 | 2) end
    @test v == -5
    @pragma "omp atomic read" v = x[1]
    @test v == -8
    @pragma "omp atomic" x[1] = x[1] * (-4 ÷ 2)
    @pragma "omp atomic read" v = x[1]
    @test v == 16
    p = x
    @pragma "omp atomic update" p[(foo(); 1)] = p[(foo(); 1)] - 16
    @pragma "omp atomic read" v = x[1]
    @test cnt == 2 && v == 0
    @pragma "omp atomic capture" begin
        p[(foo(); 1)] += 6
        v = p[(foo(); 1)]
    end
    @test cnt == 4 && v == 6
    @pragma "omp atomic capture" begin
        v = p[(foo(); 1)]
        p[(foo(); 1)] += 6
    end
    @test cnt == 6 && v == 6
    @pragma "omp atomic read" v = x[1]
    @test v == 12
    @pragma "omp atomic capture" begin
        p[(foo(); 1)] = p[(foo(); 1)] + 6
        v = p[(foo(); 1)]
    end
    @test cnt == 9 && v == 18
    @pragma "omp atomic capture" begin
        v = p[(foo(); 1)]
        p[(foo(); 1)] = p[(foo(); 1)] + 6
    end
    @test cnt == 12 && v == 18
    @pragma "omp atomic read" v = x[1]
    @test v == 24
    @pragma "omp atomic capture" begin v = p[(foo(); 1)]; p[(foo(); 1)] += 1 end
    @pragma "omp atomic capture" begin v = p[(foo(); 1)]; p[(foo(); 1)] += 1 end
    @pragma "omp atomic capture" begin p[(foo(); 1)] += 1; v = p[(foo(); 1)] end
    @pragma "omp atomic capture" begin p[(foo(); 1)] += 1; v = p[(foo(); 1)] end
    @test cnt == 20 && v == 28
    @pragma "omp atomic capture" begin v = p[(foo(); 1)]; p[(foo(); 1)] -= 1 end
    @pragma "omp atomic capture" begin v = p[(foo(); 1)]; p[(foo(); 1)] -= 1 end
    @pragma "omp atomic capture" begin p[(foo(); 1)] -= 1; v = p[(foo(); 1)] end
    @pragma "omp atomic capture" begin p[(foo(); 1)] -= 1; v = p[(foo(); 1)] end
    @test cnt == 28 && v == 24
    return 0
end

main()
