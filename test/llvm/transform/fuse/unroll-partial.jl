# Translated to Julia from openmp/runtime/test/transform/fuse/unroll-partial.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# fuse restores the variable of a partially unrolled loop it consumes.
using OMP, Test

const output = String[]

function main()
    i, j = -1, -1
    @pragma "omp fuse" begin
        @pragma "omp unroll partial(2)" for outer i in 0:4
        end
        for outer j in 0:4
        end
    end
    push!(output, "i=$i j=$j")
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "i=4 j=4",
]
