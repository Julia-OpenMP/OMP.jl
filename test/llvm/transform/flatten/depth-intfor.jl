# Translated to Julia from openmp/runtime/test/transform/flatten/depth-intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# 'depth(3)' fully flattens a three-deep perfectly nested loop into one loop.
# This verifies that the flattened loop preserves the exact row-major
# visitation order of the original nest, including non-unit steps and non-zero
# start values.
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp flatten depth(3)" for i in 7:2:10
        for j in 1:3
            for k in 0:1
                push!(output, "i=$i j=$j k=$k")
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7 j=1 k=0",
    "i=7 j=1 k=1",
    "i=7 j=2 k=0",
    "i=7 j=2 k=1",
    "i=7 j=3 k=0",
    "i=7 j=3 k=1",
    "i=9 j=1 k=0",
    "i=9 j=1 k=1",
    "i=9 j=2 k=0",
    "i=9 j=2 k=1",
    "i=9 j=3 k=0",
    "i=9 j=3 k=1",
    "done",
]
