# Translated to Julia from openmp/runtime/test/transform/flatten/depth-partial.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# A depth(2) clause on a three-deep loop nest flattens only the outermost two
# loops; the innermost loop is left untouched and executes normally inside the
# flattened loop body.
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp flatten depth(2)" for i in 5:2:10
        for j in 1:2:6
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
    "i=5 j=1 k=0",
    "i=5 j=1 k=1",
    "i=5 j=3 k=0",
    "i=5 j=3 k=1",
    "i=5 j=5 k=0",
    "i=5 j=5 k=1",
    "i=7 j=1 k=0",
    "i=7 j=1 k=1",
    "i=7 j=3 k=0",
    "i=7 j=3 k=1",
    "i=7 j=5 k=0",
    "i=7 j=5 k=1",
    "i=9 j=1 k=0",
    "i=9 j=1 k=1",
    "i=9 j=3 k=0",
    "i=9 j=3 k=1",
    "i=9 j=5 k=0",
    "i=9 j=5 k=1",
    "done",
]
