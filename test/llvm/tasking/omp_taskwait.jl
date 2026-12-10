# Translated to Julia from openmp/runtime/test/tasking/omp_taskwait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_taskwait()
    result1 = 0  # Stores number of not finished tasks after the taskwait
    result2 = 0  # Stores number of wrong array elements at the end
    array = Vector{Int}(undef, NUM_TASKS)

    # fill array
    for i in 0:NUM_TASKS-1
        array[i+1] = 0
    end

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
                    array[myi+1] = 1
                end
            end
            @pragma "omp taskwait"
            # check if all tasks were finished
            for i in 0:NUM_TASKS-1
                if array[i+1] != 1
                    result1 += 1
                end
            end

            # generate some more tasks which now shall overwrite
            # the values in the tids array
            for i in 0:NUM_TASKS-1
                myi = i
                @pragma "omp task" begin
                    array[myi+1] = 2
                end
            end
        end
    end

    # final check, if all array elements contain the right values:
    for i in 0:NUM_TASKS-1
        if array[i+1] != 2
            result2 += 1
        end
    end
    return result1 == 0 && result2 == 0
end

for _ in 1:REPETITIONS
    @test test_omp_taskwait()
end
