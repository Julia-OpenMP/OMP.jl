# Translated to Julia from openmp/runtime/test/api/omp_in_parallel.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

# Checks that false is returned when called from serial region
# and true is returned when called within parallel region.
function test_omp_in_parallel()
    serial = 1
    isparallel = 0
    serial = omp_in_parallel()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            isparallel = omp_in_parallel()
        end
    end
    return serial == 0 && isparallel != 0
end

# the test requires more than 1 thread to pass
omp_set_dynamic(0)  # disable dynamic adjustment of threads
if omp_get_max_threads() == 1
    omp_set_num_threads(2)  # set 2 threads if no HW resources available
end

for _ in 1:REPETITIONS
    @test test_omp_in_parallel()
end
