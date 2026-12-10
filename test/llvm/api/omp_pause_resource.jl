# Translated to Julia from openmp/runtime/test/api/omp_pause_resource.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_pause_resource()
    fails = 0
    nthreads = 0
    my_dev = omp_get_initial_device()

    @pragma "omp parallel" begin
        @pragma "omp single" nthreads = omp_get_num_threads()
    end

    if omp_pause_resource(omp_pause_soft, my_dev) != 0
        fails += 1
    end

    @pragma "omp parallel shared(nthreads)" begin
        @pragma "omp single" nthreads = omp_get_num_threads()
    end

    if nthreads == 0
        fails += 1
    end
    if omp_pause_resource(omp_pause_hard, my_dev) != 0
        fails += 1
    end
    nthreads = 0

    @pragma "omp parallel shared(nthreads)" begin
        @pragma "omp single" nthreads = omp_get_num_threads()
    end

    if nthreads == 0
        fails += 1
    end
    if omp_pause_resource_all(omp_pause_soft) != 0
        fails += 1
    end
    nthreads = 0

    @pragma "omp parallel shared(nthreads)" begin
        @pragma "omp single" nthreads = omp_get_num_threads()
    end

    if nthreads == 0
        fails += 1
    end
    return fails == 0
end

for _ in 1:REPETITIONS
    @test test_omp_pause_resource()
end
