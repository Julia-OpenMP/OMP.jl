# Translated to Julia from openmp/runtime/test/worksharing/sections/omp_sections_nowait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# This test will hang if the nowait is not working properly
#
# It relies on a thread skipping to the second sections construct to
# release the threads in the first sections construct
#
# Also, since scheduling of sections is implementation defined, it is
# necessary to have all four sections in the second sections construct
# release the threads since we can't guarantee which section a single thread
# will execute.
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
    @pragma "omp flush(release)"
    @pragma "omp atomic" count += 1
end

function test_omp_sections_nowait()
    global count
    release[] = 0
    count = 0

    @pragma "omp parallel num_threads(4)" begin
        rank = omp_get_thread_num()
        @pragma "omp sections nowait" begin
            @pragma "omp section" begin
                wait_for_release_then_increment(rank)
            end
            @pragma "omp section" begin
                wait_for_release_then_increment(rank)
            end
            @pragma "omp section" begin
                wait_for_release_then_increment(rank)
            end
            @pragma "omp section" begin
                @pragma "omp atomic" count += 1
            end
        end
        # Begin of second sections environment
        @pragma "omp sections" begin
            @pragma "omp section" begin
                release_and_increment(rank)
            end
            @pragma "omp section" begin
                release_and_increment(rank)
            end
            @pragma "omp section" begin
                release_and_increment(rank)
            end
            @pragma "omp section" begin
                release_and_increment(rank)
            end
        end
    end
    # Check to make sure all eight sections were executed
    return count == 8
end

for _ in 1:REPETITIONS
    @test test_omp_sections_nowait()
end
