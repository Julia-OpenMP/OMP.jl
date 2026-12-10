# Translated to Julia from openmp/runtime/test/worksharing/single/omp_single_nowait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# This test will hang if the nowait is not working properly
#
# It relies on a one thread skipping to the last single construct to
# release the threads in the first three single constructs
using OMP, Test
include("../../omp_testsuite.h.jl")

const release = Threads.Atomic{Int}(0)
count::Int = 0

function wait_for_release_then_increment(rank)
    global count
    while release[] == 0 end
    @pragma "omp atomic" count += 1
end

function release_and_increment(rank)
    global count
    release[] = 1
    @pragma "omp atomic" count += 1
end

function test_omp_single_nowait()
    global count
    release[] = 0
    count = 0

    @pragma "omp parallel num_threads(4)" begin
        rank = omp_get_thread_num()
        @pragma "omp single nowait" begin
            wait_for_release_then_increment(rank)
        end
        @pragma "omp single nowait" begin
            wait_for_release_then_increment(rank)
        end
        @pragma "omp single nowait" begin
            wait_for_release_then_increment(rank)
        end

        @pragma "omp single" begin
            release_and_increment(rank)
        end
    end
    # Check to make sure all four singles were executed
    return count == 4
end

for _ in 1:REPETITIONS
    @test test_omp_single_nowait()
end
