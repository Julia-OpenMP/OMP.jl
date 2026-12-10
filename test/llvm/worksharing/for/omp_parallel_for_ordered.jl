# Translated to Julia from openmp/runtime/test/worksharing/for/omp_parallel_for_ordered.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

last_i::Int = 0

i::Int = 0
@pragma "omp threadprivate(i)"

# Variable ii is used to avoid problems with a threadprivate variable used as a loop
# index. See test omp_threadprivate_for.
ii::Int = 0
@pragma "omp threadprivate(ii)"

# Utility function: returns true if the passed argument is larger than
# the argument of the last call of this function.
function check_i_islarger2(i)
    global last_i
    islarger = i > last_i
    last_i = i
    return islarger
end

function test_omp_parallel_for_ordered()
    global last_i, ii
    local i

    sum = 0
    is_larger = true
    last_i = 0
    @pragma "omp parallel for schedule(static,1) private(i) ordered" for i in 1:99
        ii = i
        @pragma "omp ordered" begin
            is_larger = check_i_islarger2(ii) && is_larger
            sum = sum + ii
        end
    end
    known_sum = (99 * 100) ÷ 2
    return (known_sum == sum) && is_larger
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_for_ordered()
end
