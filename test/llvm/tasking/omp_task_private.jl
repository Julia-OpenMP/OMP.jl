# Translated to Julia from openmp/runtime/test/tasking/omp_task_private.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_private()
    sum = 0
    result = 0  # counts the wrong sums from tasks

    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                @pragma "omp task private(sum) shared(result, known_sum)" begin
                    # if sum is private, initialize to 0
                    sum = 0
                    for j in 0:LOOPCOUNT
                        @pragma "omp flush"
                        sum += j
                    end
                    # check if calculated sum was right
                    if sum != known_sum
                        @pragma "omp critical" result += 1
                    end
                end
            end
        end
    end
    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_task_private()
end
