# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_nowait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# This test will hang if the nowait is not working properly.
#
# It relies on a thread skipping to the second for construct to
# release the threads in the first for construct.
#
# Also, we use static scheduling to guarantee that one
# thread will make it to the second for construct.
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

function test_omp_for_nowait()
    global count
    release[] = 0
    count = 0

    @pragma "omp parallel num_threads(4)" begin
        rank = omp_get_thread_num()

        @pragma "omp for schedule(static) nowait" for i in 0:3
            if i < 3
                wait_for_release_then_increment(rank)
            else
                @pragma "omp atomic" count += 1
            end
        end

        @pragma "omp for schedule(static)" for i in 0:3
            release_and_increment(rank)
        end
    end
    return count == 8
end

for _ in 1:REPETITIONS
    @test test_omp_for_nowait()
end
