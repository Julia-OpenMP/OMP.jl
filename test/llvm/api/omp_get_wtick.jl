# Translated to Julia from openmp/runtime/test/api/omp_get_wtick.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_get_wtick()
    tick = -1.0
    tick = omp_get_wtick()
    return tick > 0.0 && tick <= 0.01
end

for _ in 1:REPETITIONS
    @test test_omp_get_wtick()
end
