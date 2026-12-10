# Translated to Julia from openmp/runtime/test/tasking/omp_taskloop_grainsize.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Test for taskloop
# Method: calculate how many times the iteration space is dispatched
#     and judge if each dispatch has the requested grainsize
# It is possible for two adjacent chunks are executed by the same thread
using OMP, Test
include("../omp_testsuite.h.jl")

const CFDMAX_SIZE = 1120

function test_omp_taskloop_grainsize()
    result = 0
    tids = Vector{Int}(undef, CFDMAX_SIZE)

    for grainsize in 1:47
        count = tmp_count = num_off = 0

        for i in 0:CFDMAX_SIZE-1
            tids[i+1] = -1
        end

        @pragma "omp parallel shared(tids)" begin
            @pragma "omp masked" begin
                @pragma "omp taskloop grainsize(grainsize)" for i in 0:CFDMAX_SIZE-1
                    tids[i+1] = omp_get_thread_num()
                end
            end
        end

        for i in 0:CFDMAX_SIZE-1
            if tids[i+1] == -1
                result += 1
            end
        end

        for i in 0:CFDMAX_SIZE-2
            if tids[i+1] != tids[i+2]
                count += 1
            end
        end

        tmp = Vector{Int}(undef, count + 1)
        tmp[1] = 1

        for i in 0:CFDMAX_SIZE-2
            if tmp_count > count
                break
            end
            if tids[i+1] != tids[i+2]
                tmp_count += 1
                tmp[tmp_count+1] = 1
            else
                tmp[tmp_count+1] += 1
            end
        end

        # is grainsize statement working?
        num_tasks = CFDMAX_SIZE ÷ grainsize
        multiple1 = CFDMAX_SIZE ÷ num_tasks
        multiple2 = CFDMAX_SIZE ÷ num_tasks + 1
        for i in 0:count-1
            # it is possible for 2 adjacent chunks assigned to a same thread
            if tmp[i+1] % multiple1 != 0 && tmp[i+1] % multiple2 != 0
                num_off += 1
            end
        end

        if num_off > 1
            result += 1
        end
    end
    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_taskloop_grainsize()
end
