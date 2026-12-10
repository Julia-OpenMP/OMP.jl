# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-stacked-tile.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# collapse(2) on stacked tiles: only outer floor+tile consumed (works).
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp parallel for collapse(2) num_threads(1)" @pragma "omp tile sizes(2)" @pragma "omp tile sizes(4)" for i in 0:5
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0",
    "i=1",
    "i=2",
    "i=3",
    "i=4",
    "i=5",
    "done",
]
