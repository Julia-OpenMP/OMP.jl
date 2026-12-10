# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/for-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

M(x, y, z) = O(x, y, z)
O(x, y, z) = Symbol(x, :_, y, :_, z)

F = "taskloop"
G = :taskloop
S = ""
N(x) = M(x, G, :normal)
include("for-2.h.jl")

F = "taskloop simd"
G = :taskloop_simd
S = ""
include("for-2.h.jl")

function main()
    err = 0
    @pragma "omp parallel reduction(|: err)" begin
        @pragma "omp single" begin
            if test_taskloop_normal() != 0 || test_taskloop_simd_normal() != 0
                err = 1
            end
        end
    end
    @test err == 0
end

main()
