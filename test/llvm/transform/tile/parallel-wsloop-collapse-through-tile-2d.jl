# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-through-tile-2d.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# 2-D tile consumed by collapse(4) (full) and collapse(3) (partial).
using OMP, Test

const output = String[]

function main()
    push!(output, "full4")
    @pragma "omp parallel for collapse(4) num_threads(1)" @pragma "omp tile sizes(2, 2)" for i in 0:2
        for j in 0:2
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "part3")
    @pragma "omp parallel for collapse(3) num_threads(1)" @pragma "omp tile sizes(2, 2)" for i in 0:2
        for j in 0:3
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "full4",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "i=0 j=2",
    "i=1 j=2",
    "i=2 j=0",
    "i=2 j=1",
    "i=2 j=2",
    "part3",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "i=0 j=2",
    "i=0 j=3",
    "i=1 j=2",
    "i=1 j=3",
    "i=2 j=0",
    "i=2 j=1",
    "i=2 j=2",
    "i=2 j=3",
    "done",
]
