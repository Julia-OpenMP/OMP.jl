# Translated to Julia from openmp/runtime/test/parallel/omp_nested.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

# Test if the compiler supports nested parallelism
# By Chunhua Liao, University of Houston
# Oct. 2005
function test_omp_nested()
    if omp_get_max_threads() > 4
        omp_set_num_threads(4)
    end
    if omp_get_max_threads() < 2
        omp_set_num_threads(2)
    end

    counter = 0
    # omp_set_nested(1), removed in OpenMP 6.0
    omp_set_max_active_levels(omp_get_supported_active_levels())
    omp_set_max_active_levels(omp_get_supported_active_levels())

    @pragma "omp parallel shared(counter)" begin
        @pragma "omp critical" counter += 1
        @pragma "omp parallel" begin
            @pragma "omp critical" counter -= 1
        end
    end
    return counter != 0
end

for _ in 1:REPETITIONS
    @test test_omp_nested()
end
