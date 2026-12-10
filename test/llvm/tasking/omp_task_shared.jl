# Translated to Julia from openmp/runtime/test/tasking/omp_task_shared.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_imp_shared()
    result = 0
    i = 0

    @pragma "omp parallel" begin
        @pragma "omp single" for k in 0:NUM_TASKS-1
            @pragma "omp task shared(i)" begin
                @pragma "omp atomic" i += 1
                # this should be shared implicitly
            end
        end
    end
    result = i
    return result == NUM_TASKS
end

for _ in 1:REPETITIONS
    @test test_omp_task_imp_shared()
end
