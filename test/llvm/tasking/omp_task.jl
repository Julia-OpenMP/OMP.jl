# Translated to Julia from openmp/runtime/test/tasking/omp_task.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task()
    tids = Vector{Int}(undef, NUM_TASKS)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                # First we have to store the value of the loop index in a new variable
                # which will be private for each task because otherwise it will be overwritten
                # if the execution of the task takes longer than the time which is needed to
                # enter the next step of the loop!
                myi = i
                @pragma "omp task" begin
                    my_sleep(SLEEPTIME)
                    tids[myi+1] = omp_get_thread_num()
                end
            end
        end
    end

    # Now we ckeck if more than one thread executed the tasks.
    for i in 1:NUM_TASKS-1
        if tids[1] != tids[i+1]
            return true
        end
    end
    return false
end

if omp_get_max_threads() < 2
    omp_set_num_threads(8)
end

for _ in 1:REPETITIONS
    @test test_omp_task()
end
