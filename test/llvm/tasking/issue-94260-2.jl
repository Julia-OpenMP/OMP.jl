# Translated to Julia from openmp/runtime/test/tasking/issue-94260-2.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function test_omp_parallel_num_threads()
    max_threads = 0

    num_failed = 0
    @pragma "omp task" begin end

    # first we check how many threads are available
    @pragma "omp parallel" begin
        @pragma "omp task" begin end
        @pragma "omp masked" max_threads = omp_get_num_threads()
    end

    # we increase the number of threads from one to maximum:
    for threads in 1:max_threads
        nthreads = 0
        @pragma "omp parallel reduction(+: num_failed) num_threads(threads)" begin
            @pragma "omp task" begin end
            num_failed = num_failed + !(threads == omp_get_num_threads())
            @pragma "omp atomic" nthreads += 1
        end
        num_failed = num_failed + !(nthreads == threads)
    end
    return num_failed == 0
end

for _ in 1:100
    @test test_omp_parallel_num_threads()
end
