# Translated to Julia from openmp/runtime/test/transform/flatten/tile-on-flatten.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp tile sizes(2)" @pragma "omp flatten" for i in 0:1
        for j in 0:1
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    # Tile consumes the single loop produced by flatten. For this nest the
    # tiled 1-D product still visits every (i, j) in row-major order.
    "do",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "done",
]
