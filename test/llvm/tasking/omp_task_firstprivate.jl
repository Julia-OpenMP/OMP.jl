# Translated to Julia from openmp/runtime/test/tasking/omp_task_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_firstprivate()
    sum = 1234
    result = 0  # counts the wrong sums from tasks

    known_sum = 1234 + (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                @pragma "omp task firstprivate(sum)" begin
                    for j in 0:LOOPCOUNT
                        @pragma "omp flush"
                        sum += j
                    end

                    # check if calculated sum was right
                    if sum != known_sum
                        @pragma "omp critical" begin
                            result += 1
                        end
                    end
                end
            end
        end
    end
    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_task_firstprivate()
end
