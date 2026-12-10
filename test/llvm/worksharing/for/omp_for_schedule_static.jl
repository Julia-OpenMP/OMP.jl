# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_schedule_static.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

const CFSMAX_SIZE = 1000
const MAX_TIME = 0.01

const SLEEPTIME = 0.0005

function test_omp_for_schedule_static()
    local threads
    counter = 0
    tmp_count = 1
    result = true

    chunk_size = 7
    tids = Vector{Int}(undef, CFSMAX_SIZE + 1)
    notout = Threads.Atomic{Int}(1)
    maxiter = Threads.Atomic{Int}(0)

    @pragma "omp parallel shared(tids, counter)" begin
        @pragma "omp single" begin
            threads = omp_get_num_threads()
        end
    end

    if threads < 2
        omp_set_num_threads(2)
        threads = 2
    end
    tids[CFSMAX_SIZE+1] = -1  # setting endflag
    @pragma "omp parallel shared(tids)" begin
        tid = omp_get_thread_num()

        @pragma "omp for nowait schedule(static, chunk_size)" for j in 0:CFSMAX_SIZE-1
            count = 0.0
            @pragma "omp flush(maxiter)"
            if j > maxiter[]
                @pragma "omp critical" begin
                    maxiter[] = j
                end
            end
            while notout[] != 0 && (count < MAX_TIME) && (maxiter[] == j)
                @pragma "omp flush(maxiter, notout)"
                my_sleep(SLEEPTIME)
                count += SLEEPTIME
            end
            tids[j+1] = tid
        end
        notout[] = 0
        @pragma "omp flush(maxiter, notout)"
    end

    # analysing the data in array tids

    lasttid = tids[1]
    tmp_count = 0

    for i in 0:CFSMAX_SIZE
        # If the work  was done by the same thread increase tmp_count by one.
        if tids[i+1] == lasttid
            tmp_count += 1
            continue
        end

        # Check if the next thread had has the right thread number. When finding
        # threadnumber -1 the end should be reached.
        if tids[i+1] == (lasttid + 1) % threads || tids[i+1] == -1
            # checking for the right chunk size
            if tmp_count == chunk_size
                tmp_count = 1
                lasttid = tids[i+1]
            else
                # If the chunk size was wrong, check if the end was reached
                if tids[i+1] == -1
                    if i == CFSMAX_SIZE
                        break
                    else
                        result = false
                    end
                else
                    result = false
                end
            end
        else
            result = false
        end
    end

    return result
end

for _ in 1:REPETITIONS
    @test test_omp_for_schedule_static()
end
