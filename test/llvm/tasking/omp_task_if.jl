# Translated to Julia from openmp/runtime/test/tasking/omp_task_if.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_if()
    result = false

    count = 0
    condition_false = (count == 1)
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task if(condition_false) shared(count, result)" begin
                my_sleep(SLEEPTIME)
                @pragma "omp critical" result = (0 == count)
            end
            @pragma "omp critical" count = 1
        end
    end
    return result
end

for _ in 1:REPETITIONS
    @test test_omp_task_if()
end
