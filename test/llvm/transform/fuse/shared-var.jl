# Translated to Julia from openmp/runtime/test/transform/fuse/shared-var.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Loops of a fused sequence share one iteration variable. After the construct
# the variable must hold the loop-exit value of the last loop of the sequence,
# as without the directive, also when that loop is a consumed transformation.
using OMP, Test

const output = String[]

function test_reverse_last()
    i = -1
    @pragma "omp fuse" begin
        for outer i in 0:3
        end
        @pragma "omp reverse" for outer i in 0:5
        end
    end
    push!(output, "reverse_last: i=$i")
end

function test_unroll_last()
    i = -1
    @pragma "omp fuse" begin
        for outer i in 0:3
        end
        @pragma "omp unroll partial(2)" for outer i in 0:5
        end
    end
    push!(output, "unroll_last: i=$i")
end

function main()
    test_reverse_last()
    test_unroll_last()
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "reverse_last: i=5",
    "unroll_last: i=5",
]
