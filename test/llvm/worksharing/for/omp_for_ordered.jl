# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_ordered.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

last_i::Int = 0

# Utility function to check that i is increasing monotonically
# with each call
function check_i_islarger(i)
    global last_i
    islarger = i > last_i
    last_i = i
    return islarger
end

function test_omp_for_ordered()
    global last_i
    is_larger = true

    last_i = 0
    sum = 0

    @pragma "omp parallel" begin
        my_islarger = true
        @pragma "omp for schedule(static,1) ordered" for i in 1:99
            @pragma "omp ordered" begin
                my_islarger = check_i_islarger(i) && my_islarger
                sum = sum + i
            end
        end
        @pragma "omp critical" begin
            is_larger = is_larger && my_islarger
        end
    end

    known_sum = (99 * 100) ÷ 2
    return (known_sum == sum) && is_larger
end

for _ in 1:REPETITIONS
    @test test_omp_for_ordered()
end
