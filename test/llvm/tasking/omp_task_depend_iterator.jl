# Translated to Julia from openmp/runtime/test/tasking/omp_task_depend_iterator.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test is imported from SOLLVE: 5.0/task/test_task_depend_iterator.cpp
# SOLLVE page: https://github.com/SOLLVE/sollve_vv
#
# OpenMP API Version 5.0 Nov 2020
#
# This test is for the iterator modifier when used with the task depend
# clause. This modifier should create an iterator that expands to multiple values
# inside the clause they appear. In this particular test case the iterator expands into
# several values creating several dependencies at the same time.
using OMP, Test
include("../omp_testsuite.h.jl")

function test_omp_task_depend_iterator()
    ptr = [0, 4, 5, 6, 7, 8, 9, 10, 11]
    cols = [1, 2, 3, 4, 5, 5, 6, 6, 7, 7, 8]
    threadOrder = Int[]
    threadOrderError = false
    @pragma "omp parallel num_threads(8)" begin
        @pragma "omp single" begin
            for i in 0:7
                pos = ptr[i+1]
                size = ptr[i+2] - ptr[i+1]
                @pragma "omp task depend(iterator(it = 0:size-1), in: ptr[cols[pos+it+1]+1]) depend(out: ptr[i+1])" begin
                    @pragma "omp critical" begin
                        push!(threadOrder, i)
                    end
                end
            end
        end
    end

    # store the indices of the execution order of generated tasks in idx[]
    # (std::find returns the end iterator, past the last element, when not found)
    idx = Vector{Int}(undef, 8)
    for i in 0:7
        idx[i+1] = something(findfirst(==(i), threadOrder), length(threadOrder) + 1)
    end

    # verify that dependencies are met in the order
    if idx[1] != 1
        threadOrderError |= true
    end
    if idx[2] > idx[6] || idx[3] > idx[6]
        threadOrderError |= true
    end
    if idx[4] > idx[7] || idx[5] > idx[7]
        threadOrderError |= true
    end
    if idx[6] > idx[8] || idx[7] > idx[8]
        threadOrderError |= true
    end

    sort!(threadOrder)
    for i in 0:7
        threadOrderError = (threadOrder[i+1] != i) || threadOrderError
    end

    # FALSE If dependencies between tasks were not enforced in the correct order.
    return !threadOrderError
end

for _ in 1:REPETITIONS
    @test test_omp_task_depend_iterator()
end
