# Translated to Julia from openmp/runtime/test/api/omp_get_num_devices.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_get_num_devices()
    # checks that omp_get_device_num
    num_devices = omp_get_num_devices()

    return num_devices == 0
end

for _ in 1:REPETITIONS
    @test test_omp_get_num_devices()
end
