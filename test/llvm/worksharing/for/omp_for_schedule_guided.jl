# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_schedule_guided.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Test for guided scheduling
# Ensure threads get chunks interleavely first
# Then judge the chunk sizes are decreasing to a stable value
# Modified by Chunhua Liao
# For example, 100 iteration on 2 threads, chunksize 7
# one line for each dispatch, 0/1 means thread id
# 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0  24
# 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1        18
# 0 0 0 0 0 0 0 0 0 0 0 0 0 0            14
# 1 1 1 1 1 1 1 1 1 1                10
# 0 0 0 0 0 0 0 0                   8
# 1 1 1 1 1 1 1                   7
# 0 0 0 0 0 0 0                   7
# 1 1 1 1 1 1 1                   7
# 0 0 0 0 0                     5
using OMP, Test
include("../../omp_testsuite.h.jl")

const CFSMAX_SIZE = 1000
const MAX_TIME = 0.005

const SLEEPTIME = 0.0001

function test_omp_for_schedule_guided()
    local threads

    tids = Vector{Int}(undef, CFSMAX_SIZE + 1)
    maxiter = Threads.Atomic{Int}(0)
    result = true
    notout = Threads.Atomic{Int}(1)

    # Testing if enough threads are available for this check.
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            threads = omp_get_num_threads()
        end
    end

    # ensure there are at least two threads
    if threads < 2
        omp_set_num_threads(2)
        threads = 2
    end

    # Now the real parallel work:
    # Each thread will start immediately with the first chunk.
    @pragma "omp parallel shared(tids, maxiter)" begin
        tid = omp_get_thread_num()

        @pragma "omp for nowait schedule(guided)" for j in 0:CFSMAX_SIZE-1
            count = 0.0
            @pragma "omp flush(maxiter)"
            if j > maxiter[]
                @pragma "omp critical" begin
                    maxiter[] = j
                end
            end
            @pragma "omp flush(maxiter, notout)"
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

    # evaluation of the values
    determined_chunksize = 1
    last_threadnr = tids[1]
    global_chunknr = 0
    openwork = CFSMAX_SIZE
    local_chunknr = Vector{Int}(undef, threads)
    c = 1.0

    for i in 0:threads-1
        local_chunknr[i+1] = 0
    end

    tids[CFSMAX_SIZE+1] = -1

    # determine the number of global chunks
    for i in 1:CFSMAX_SIZE
        if last_threadnr == tids[i+1]
            determined_chunksize += 1
        else
            global_chunknr += 1
            local_chunknr[last_threadnr+1] += 1
            last_threadnr = tids[i+1]
            determined_chunksize = 1
        end
    end
    # now allocate the memory for saving the sizes of the global chunks
    chunksizes = Vector{Int}(undef, global_chunknr)

    # Evaluate the sizes of the global chunks
    global_chunknr = 0
    determined_chunksize = 1
    last_threadnr = tids[1]
    for i in 1:CFSMAX_SIZE
        # If the threadnumber was the same as before increase the
        # detected chunksize for this chunk otherwise set the detected
        # chunksize again to one and save the number of the next
        # thread in last_threadnr.
        if last_threadnr == tids[i+1]
            determined_chunksize += 1
        else
            chunksizes[global_chunknr+1] = determined_chunksize
            global_chunknr += 1
            local_chunknr[last_threadnr+1] += 1
            last_threadnr = tids[i+1]
            determined_chunksize = 1
        end
    end

    # identify the constant c for the exponential
    # decrease of the chunksize
    expected_chunk_size = openwork ÷ threads
    c = chunksizes[1] / expected_chunk_size

    for i in 0:global_chunknr-1
        # calculate the new expected chunksize
        if expected_chunk_size > 1
            expected_chunk_size = trunc(Int, c * openwork / threads)
        end
        # check if chunksize is inside the rounding errors
        if abs(chunksizes[i+1] - expected_chunk_size) >= 2
            result = false
            return false
        end

        # calculating the remaining amount of work
        openwork -= chunksizes[i+1]
    end
    return result
end

for _ in 1:REPETITIONS
    @test test_omp_for_schedule_guided()
end
