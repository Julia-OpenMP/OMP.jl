# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_schedule_auto.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

sum1::Int = 0
@pragma "omp threadprivate(sum1)"

function test_omp_for_auto()
    global sum1
    sum = 0
    sum0 = 12345

    # array which keeps track of which threads participated in the for loop
    # e.g., given 4 threads, [ 0 | 1 | 1 | 0 ] implies
    #       threads 0 and 3 did not, threads 1 and 2 did
    max_threads = omp_get_max_threads()
    active_threads = Vector{Int}(undef, max_threads)
    for j in 0:max_threads-1
        active_threads[j+1] = 0
    end

    @pragma "omp parallel" begin
        sum1 = 0
        @pragma "omp for firstprivate(sum0) schedule(auto)" for i in 1:LOOPCOUNT
            active_threads[omp_get_thread_num()+1] = 1
            sum0 = sum0 + i
            sum1 = sum0
        end

        @pragma "omp critical" begin
            sum = sum + sum1
        end
    end

    # count the threads that participated (sum is stored in threadsnum)
    threadsnum = 0
    for j in 0:max_threads-1
        if active_threads[j+1] != 0
            threadsnum += 1
        end
    end

    known_sum = 12345 * threadsnum + (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_for_auto()
end
