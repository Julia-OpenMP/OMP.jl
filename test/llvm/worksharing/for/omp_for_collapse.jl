# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_collapse.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

last_i::Int = 0

# Utility function to check that i is increasing monotonically
# with each call
function check_i_islarger(i)
    global last_i
    if i == 1
        last_i = 0
    end
    islarger = (i >= last_i) && (i - last_i <= 1)
    last_i = i
    return islarger
end

function test_omp_for_collapse()
    is_larger = true

    @pragma "omp parallel" begin
        my_islarger = true
        @pragma "omp for private(i,j) schedule(static,1) collapse(2) ordered" for i in 1:99
            for j in 1:99
                @pragma "omp ordered" my_islarger = check_i_islarger(i) && my_islarger
            end
        end
        @pragma "omp critical" is_larger = is_larger && my_islarger
    end
    return is_larger
end

for _ in 1:REPETITIONS
    @test test_omp_for_collapse()
end
