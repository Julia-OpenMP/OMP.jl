# Translated to Julia from openmp/runtime/test/transform/tile/parallel-wsloop-collapse-through-tile-iterator.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# collapse consuming a tiled range-based-for loop.
using OMP, Test

const output = String[]

struct Range
    lo::Int
    hi::Int
end
Base.iterate(r::Range, v = r.lo) = v == r.hi ? nothing : (v, v + 1)
Base.length(r::Range) = r.hi - r.lo

function main()
    r = Range(0, 5)

    push!(output, "iter2")
    @pragma "omp parallel for collapse(2) num_threads(1)" @pragma "omp tile sizes(2)" for v in r
        push!(output, "v=$v")
    end

    push!(output, "iter3")
    @pragma "omp parallel for collapse(3) num_threads(1)" @pragma "omp tile sizes(2)" for v in r
        for j in 0:1
            push!(output, "v=$v j=$j")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "iter2",
    "v=0",
    "v=1",
    "v=2",
    "v=3",
    "v=4",
    "iter3",
    "v=0 j=0",
    "v=0 j=1",
    "v=1 j=0",
    "v=1 j=1",
    "v=2 j=0",
    "v=2 j=1",
    "v=3 j=0",
    "v=3 j=1",
    "v=4 j=0",
    "v=4 j=1",
    "done",
]
