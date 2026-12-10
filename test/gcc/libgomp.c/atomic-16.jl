# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-16.c of GCC.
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
    p = x
    @pragma "omp atomic update" p[(foo(); 1)] = 16 + 6 - p[(foo(); 1)]
    @pragma "omp atomic read" v = x[1]
    @test cnt == 2 && v == 16
    @pragma "omp atomic capture" v = p[(foo() + foo(); 1)] = p[(foo() + foo(); 1)] + 3
    @test cnt == 6 && v == 19
    @pragma "omp atomic capture" v = p[(foo(); 1)] = 12 * 1 ÷ 2 + (foo(); 0) + p[(foo(); 1)]
    @test cnt == 9 && v == 25
    @pragma "omp atomic capture" begin
        v = p[(foo() & 0) + 1]; p[(foo() & 0) + 1] = (foo(); 1) * 9 - p[(foo() & 0) + 1]
    end
    @test cnt == 13 && v == 25
    @pragma "omp atomic read" v = x[1]
    @test v == -16
    @pragma "omp atomic capture" begin
        p[(0 & foo()) + 1] = 16 - 2 + 3 + p[(0 & foo()) + 1]; v = p[(0 & foo()) + 1]
    end
    @test cnt == 16 && v == 1
    @pragma "omp atomic capture" begin
        v = p[(foo(); 1)]; p[(foo(); 1)] = (foo(); 7) != 0 ? 13 : foo() + 6
    end
    @test cnt == 19 && v == 1
    @pragma "omp atomic read" v = x[1]
    @test v == 13
    return 0
end

main()
