# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_schedule_dynamic.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Test for dynamic scheduling with chunk size
# Method: calculate how many times the iteration space is dispatched
#     and judge if each dispatch has the requested chunk size
#     unless it is the last one.
# It is possible for two adjacent chunks are assigned to the same thread
# Modified by Chunhua Liao
using OMP, Test
include("../../omp_testsuite.h.jl")

const CFDMAX_SIZE = 100
const chunk_size = 7

function test_omp_for_schedule_dynamic()
    tidsArray = Vector{Int}(undef, CFDMAX_SIZE)
    count = 0
    tmp_count = 0  # dispatch times
    result = 0

    tids = tidsArray

    @pragma "omp parallel private(tid) shared(tids)" begin
        tid = omp_get_thread_num()
        @pragma "omp for schedule(dynamic,chunk_size)" for i in 0:CFDMAX_SIZE-1
            tids[i+1] = tid
        end
    end

    for i in 0:CFDMAX_SIZE-2
        if tids[i+1] != tids[i+2]
            count += 1
        end
    end

    tmp = Vector{Int}(undef, count + 1)  # store chunk size for each dispatch
    tmp[1] = 1

    for i in 0:CFDMAX_SIZE-2
        if tmp_count > count
            break  # Error handling
        end
        if tids[i+1] != tids[i+2]
            tmp_count += 1
            tmp[tmp_count+1] = 1
        else
            tmp[tmp_count+1] += 1
        end
    end
    # is dynamic statement working?
    for i in 0:count-1
        if (tmp[i+1] % chunk_size) != 0
            # it is possible for 2 adjacent chunks assigned to a same thread
            result += 1
        end
    end
    if (tmp[count+1] % chunk_size) != (CFDMAX_SIZE % chunk_size)
        result += 1
    end
    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_for_schedule_dynamic()
end
