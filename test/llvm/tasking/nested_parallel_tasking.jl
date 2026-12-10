# Translated to Julia from openmp/runtime/test/tasking/nested_parallel_tasking.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test would hang when level instead of active level
# used to push task state.
using OMP, Test

function main()
    # If num_threads is changed to a value greater than 1, then the test passes
    @pragma "omp parallel num_threads(1)" begin
        @pragma "omp parallel" println("Hello World from thread ", omp_get_thread_num())
    end

    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            @pragma "omp task default(none)" begin
                println(omp_get_thread_num(), " is executing this task")
            end
        end
    end

    return 0
end

@test main() == 0
