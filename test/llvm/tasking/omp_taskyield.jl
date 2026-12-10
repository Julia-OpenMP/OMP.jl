# Translated to Julia from openmp/runtime/test/tasking/omp_taskyield.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_taskyield()
    count = 0
    start_tid = Vector{Int}(undef, NUM_TASKS)
    current_tid = Vector{Int}(undef, NUM_TASKS)

    for i in 0:NUM_TASKS-1
        start_tid[i+1] = 0
        current_tid[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                myi = i
                @pragma "omp task untied" begin
                    my_sleep(SLEEPTIME)
                    start_tid[myi+1] = omp_get_thread_num()
                    @pragma "omp taskyield"
                    if start_tid[myi+1] % 2 == 0
                        my_sleep(SLEEPTIME)
                        current_tid[myi+1] = omp_get_thread_num()
                    end
                end
            end
        end
    end
    for i in 0:NUM_TASKS-1
        if current_tid[i+1] == start_tid[i+1]
            count += 1
        end
    end
    return count < NUM_TASKS
end

if omp_get_max_threads() < 2
    omp_set_num_threads(8)
end

for _ in 1:REPETITIONS
    @test test_omp_taskyield()
end
