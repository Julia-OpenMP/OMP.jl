# Translated to Julia from openmp/runtime/test/api/omp_get_device_num.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_get_device_num()
    # checks that omp_get_device_num
    device_num = omp_get_device_num()

    return device_num == omp_get_num_devices()
end

for _ in 1:REPETITIONS
    @test test_omp_get_device_num()
end
