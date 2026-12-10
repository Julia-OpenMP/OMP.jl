# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-intfor.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp parallel for collapse(3) num_threads(1)" for i in 0:2
        @pragma "omp tile sizes(3, 3)" for j in 0:3
            for k in 0:4
                push!(output, "i=$i j=$j k=$k")
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    # Full tile
    "i=0 j=0 k=0",
    "i=0 j=0 k=1",
    "i=0 j=0 k=2",
    "i=0 j=1 k=0",
    "i=0 j=1 k=1",
    "i=0 j=1 k=2",
    "i=0 j=2 k=0",
    "i=0 j=2 k=1",
    "i=0 j=2 k=2",
    # Partial tile
    "i=0 j=0 k=3",
    "i=0 j=0 k=4",
    "i=0 j=1 k=3",
    "i=0 j=1 k=4",
    "i=0 j=2 k=3",
    "i=0 j=2 k=4",
    # Partial tile
    "i=0 j=3 k=0",
    "i=0 j=3 k=1",
    "i=0 j=3 k=2",
    # Partial tile
    "i=0 j=3 k=3",
    "i=0 j=3 k=4",
    # Full tile
    "i=1 j=0 k=0",
    "i=1 j=0 k=1",
    "i=1 j=0 k=2",
    "i=1 j=1 k=0",
    "i=1 j=1 k=1",
    "i=1 j=1 k=2",
    "i=1 j=2 k=0",
    "i=1 j=2 k=1",
    "i=1 j=2 k=2",
    # Partial tiles
    "i=1 j=0 k=3",
    "i=1 j=0 k=4",
    "i=1 j=1 k=3",
    "i=1 j=1 k=4",
    "i=1 j=2 k=3",
    "i=1 j=2 k=4",
    "i=1 j=3 k=0",
    "i=1 j=3 k=1",
    "i=1 j=3 k=2",
    "i=1 j=3 k=3",
    "i=1 j=3 k=4",
    # Full tile
    "i=2 j=0 k=0",
    "i=2 j=0 k=1",
    "i=2 j=0 k=2",
    "i=2 j=1 k=0",
    "i=2 j=1 k=1",
    "i=2 j=1 k=2",
    "i=2 j=2 k=0",
    "i=2 j=2 k=1",
    "i=2 j=2 k=2",
    # Partial tiles
    "i=2 j=0 k=3",
    "i=2 j=0 k=4",
    "i=2 j=1 k=3",
    "i=2 j=1 k=4",
    "i=2 j=2 k=3",
    "i=2 j=2 k=4",
    "i=2 j=3 k=0",
    "i=2 j=3 k=1",
    "i=2 j=3 k=2",
    "i=2 j=3 k=3",
    "i=2 j=3 k=4",
    "done",
]
