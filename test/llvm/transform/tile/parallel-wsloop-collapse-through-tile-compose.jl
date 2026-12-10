# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-through-tile-compose.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# collapse consuming a tile composed with reverse.
using OMP, Test

const output = String[]

function main()
    push!(output, "rev2")
    @pragma "omp parallel for collapse(2) num_threads(1)" @pragma "omp tile sizes(2)" @pragma "omp reverse" for i in 0:4
        push!(output, "i=$i")
    end

    push!(output, "rev3")
    @pragma "omp parallel for collapse(3) num_threads(1)" @pragma "omp tile sizes(2)" @pragma "omp reverse" for i in 0:4
        for j in 0:1
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "rev2",
    "i=4",
    "i=3",
    "i=2",
    "i=1",
    "i=0",
    "rev3",
    "i=4 j=0",
    "i=4 j=1",
    "i=3 j=0",
    "i=3 j=1",
    "i=2 j=0",
    "i=2 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "i=0 j=0",
    "i=0 j=1",
    "done",
]
