# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-through-tile.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# collapse(3) reaches through a tiled loop to include the inner `j` loop.
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp parallel for collapse(3) num_threads(1)" @pragma "omp tile sizes(4)" for i in 0:5
        for j in 0:1
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "i=2 j=0",
    "i=2 j=1",
    "i=3 j=0",
    "i=3 j=1",
    "i=4 j=0",
    "i=4 j=1",
    "i=5 j=0",
    "i=5 j=1",
    "done",
]
