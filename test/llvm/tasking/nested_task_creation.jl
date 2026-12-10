# Translated to Julia from openmp/runtime/test/tasking/nested_task_creation.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test creates tasks that themselves create a new task.
# The runtime has to take care that they are correctly freed.
using OMP, Test
include("../omp_testsuite.h.jl")

function main()
    @pragma "omp task" begin
        @pragma "omp task" begin
            my_sleep(0.1)
        end
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp task" begin
                @pragma "omp task" begin
                    my_sleep(0.1)
                end
            end
        end
    end

    return 0
end

@test main() == 0
