# Translated to Julia from openmp/runtime/test/worksharing/single/omp_single_private.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

myit::Int = 0
@pragma "omp threadprivate(myit)"
myresult::Int = 0
@pragma "omp threadprivate(myresult)"

function test_omp_single_private()
    global myit, myresult
    myit = 0
    nr_threads_in_single = 0
    nr_iterations = 0
    result = 0

    @pragma "omp parallel private(i)" begin
        myresult = 0
        myit = 0
        for i in 0:LOOPCOUNT-1
            @pragma "omp single private(nr_threads_in_single) nowait" begin
                nr_threads_in_single = 0
                @pragma "omp flush"
                nr_threads_in_single += 1
                @pragma "omp flush"
                myit += 1
                myresult = myresult + nr_threads_in_single
            end
        end
        @pragma "omp critical" begin
            result += nr_threads_in_single
            nr_iterations += myit
        end
    end
    return (result == 0) && (nr_iterations == LOOPCOUNT)
end

for _ in 1:REPETITIONS
    @test test_omp_single_private()
end
