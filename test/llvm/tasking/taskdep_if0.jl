# Translated to Julia from openmp/runtime/test/tasking/taskdep_if0.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

a::Int = 0

function task1()
    global a
    my_sleep(0.5)
    a = 10
end

function task2()
    global a
    a += 1
end

function main(argc)
    global a
    @pragma "omp parallel shared(argc) num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp task depend(out: a)" task1()

            @pragma "omp task if(false) depend(inout: a)" task2()
        end
    end
    if a != 11
        return 1
    end
    return 0
end

@test main(1) == 0
