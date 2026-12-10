# Translated to Julia from openmp/runtime/test/worksharing/for/omp_parallel_for_private.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

# Utility function to spend some time in a loop
function do_some_work()
    sum = 0.0
    for i in 0:999
        sum += sqrt(i)
    end
end

function test_omp_parallel_for_private()
    sum = 0
    i2 = 0

    @pragma "omp parallel for reduction(+:sum) schedule(static,1) private(i) private(i2)" for i in 1:LOOPCOUNT
        i2 = i
        @pragma "omp flush"
        do_some_work()
        @pragma "omp flush"
        sum = sum + i2
    end
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_for_private()
end
