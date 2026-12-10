# Translated to Julia from openmp/runtime/test/tasking/omp50_task_depend_mtx3.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Tests OMP 5.0 task dependences "mutexinoutset", emulates compiler codegen
# Mutually exclusive tasks get same input dependency info array
#
# Task tree created:
#      task0 task1
#         \    / \
#         task2   task5
#           / \
#       task3  task4
#       /   \
#  task6 <-->task7  (these two are mutually exclusive)
#       \    /
#       task8
#
using OMP, Test
include("../omp_testsuite.h.jl")

checker::Int = 0  # to check if two tasks run simultaneously
err::Int = 0
const DELAY = 0.1

function mutex_task(task_id)
    global checker, err
    @pragma "omp atomic" checker += 1
    if checker != 1
        err += 1
    end
    my_sleep(DELAY)
    if checker != 1
        err += 1
    end
    @pragma "omp atomic" checker -= 1
    return 0
end

function main()
    i1 = i2 = i3 = i4 = 0
    omp_set_num_threads(2)
    @pragma "omp parallel" begin
        @pragma "omp single nowait" begin
            @pragma "omp task depend(in: i1, i2)" begin
                my_sleep(DELAY)
            end
            @pragma "omp task depend(in: i1, i3)" begin
                my_sleep(DELAY)
            end
            @pragma "omp task depend(in: i2) depend(out: i1)" begin
                my_sleep(DELAY)
            end
            @pragma "omp task depend(in: i1)" begin
                my_sleep(DELAY)
            end
            @pragma "omp task depend(out: i2)" begin
                my_sleep(DELAY + 0.1)  # wait a bit longer than task 3
            end
            @pragma "omp task depend(out: i3)" begin
                my_sleep(DELAY)
            end

            @pragma "omp task depend(mutexinoutset: i1, i4)" begin
                mutex_task(6)
            end
            @pragma "omp task depend(mutexinoutset: i1, i4)" begin
                mutex_task(7)
            end

            @pragma "omp task depend(in: i1)" begin
                my_sleep(DELAY)
            end
        end
    end
    if err == 0
        return 0
    else
        return 1
    end
end

@test main() == 0
