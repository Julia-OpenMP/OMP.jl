# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_private.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

# Utility function do spend some time in a loop
function do_some_work()
    sum = 0.0
    for i in 0:999
        sum += sqrt(Float64(i))
    end
end

sum1::Int = 0
@pragma "omp threadprivate(sum1)"

function test_omp_for_private()
    global sum1
    sum = 0

    sum0 = 0  # setting (global) sum0 = 0

    @pragma "omp parallel" begin
        sum1 = 0  # setting sum1 in each thread to 0
        @pragma "omp for private(sum0) schedule(static,1)" for i in 1:LOOPCOUNT
            sum0 = sum1
            @pragma "omp flush"
            sum0 = sum0 + i
            do_some_work()
            @pragma "omp flush"
            sum1 = sum0
        end

        @pragma "omp critical" begin
            sum = sum + sum1
        end
    end
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    return known_sum == sum
end

for _ in 1:REPETITIONS
    @test test_omp_for_private()
end
