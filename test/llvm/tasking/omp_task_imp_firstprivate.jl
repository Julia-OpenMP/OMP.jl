# Translated to Julia from openmp/runtime/test/tasking/omp_task_imp_firstprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_imp_firstprivate()
    i = 5
    result = false
    task_result = true
    @pragma "omp parallel firstprivate(i)" begin
        @pragma "omp single" begin
            for k in 0:NUM_TASKS-1
                @pragma "omp task shared(result, task_result)" begin
                    # check if i is private
                    if i != 5
                        task_result = false
                    end
                    for j in 0:NUM_TASKS-1
                        i += 1
                    end
                    # this should be firstprivate implicitly
                end
            end
            @pragma "omp taskwait"
            result = (task_result && i == 5)
        end
    end
    return result
end

for _ in 1:REPETITIONS
    @test test_omp_task_imp_firstprivate()
end
