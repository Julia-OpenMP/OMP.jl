# Translated to Julia from openmp/runtime/test/tasking/omp_task_final.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_final()
    tids = Vector{Int}(undef, NUM_TASKS)
    includedtids = Vector{Int}(undef, NUM_TASKS)
    error = 0
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                # First we have to store the value of the loop index in a new variable
                # which will be private for each task because otherwise it will be overwritten
                # if the execution of the task takes longer than the time which is needed to
                # enter the next step of the loop!
                myi = i

                @pragma "omp task final(i >= 10)" begin
                    tids[myi+1] = omp_get_thread_num()
                    # we generate included tasks for final tasks
                    if myi >= 10
                        included = myi
                        @pragma "omp task" begin
                            my_sleep(SLEEPTIME)
                            includedtids[included+1] = omp_get_thread_num()
                        end
                        my_sleep(SLEEPTIME)
                    end
                end
            end
        end
    end

    # Now we ckeck if more than one thread executed the final task and its included task.
    for i in 10:NUM_TASKS-1
        if tids[i+1] != includedtids[i+1]
            error += 1
        end
    end
    return error == 0
end

for _ in 1:REPETITIONS
    @test test_omp_task_final()
end
