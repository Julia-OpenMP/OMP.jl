# Translated to Julia from openmp/runtime/test/tasking/omp_taskloop_num_tasks.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Test for taskloop
# Method: calculate how many times the iteration space is dispatched
#     and judge if each dispatch has the requested grainsize
# It is possible for two adjacent chunks are executed by the same thread
using OMP, Test
include("../omp_testsuite.h.jl")

const CFDMAX_SIZE = 1120

function test_omp_taskloop_num_tasks()
    result = 0

    for num_tasks in 1:119
        count = 0
        tids = Vector{Int}(undef, CFDMAX_SIZE)

        @pragma "omp parallel shared(tids)" begin
            @pragma "omp masked" begin
                @pragma "omp taskloop num_tasks(num_tasks)" for i in 0:CFDMAX_SIZE-1
                    tids[i+1] = omp_get_thread_num()
                end
            end
        end

        for i in 0:CFDMAX_SIZE-2
            if tids[i+1] != tids[i+2]
                count += 1
            end
        end

        if count > num_tasks
            result += 1
        end
    end

    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_taskloop_num_tasks()
end
