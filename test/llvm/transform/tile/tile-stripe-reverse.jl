# Translated to Julia from openmp/runtime/test/transform/tile/tile-stripe-reverse.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# tile/stripe over a reverse that is not the innermost affected loop must
# keep the reversal (regression test for #222401).
using OMP, Test

const output = String[]

function main()
    push!(output, "tile")
    @pragma "omp tile sizes(2, 2)" @pragma "omp reverse" for i in 0:3
        for j in 0:3
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "stripe")
    @pragma "omp stripe sizes(2, 2)" @pragma "omp reverse" for i in 0:3
        for j in 0:3
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "nested")
    @pragma "omp tile sizes(2, 2)" @pragma "omp reverse" for j in 0:3
        @pragma "omp reverse" for i in 0:3
            push!(output, "j=$j i=$i")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "tile",
    "i=3 j=0",
    "i=3 j=1",
    "i=2 j=0",
    "i=2 j=1",
    "i=3 j=2",
    "i=3 j=3",
    "i=2 j=2",
    "i=2 j=3",
    "i=1 j=0",
    "i=1 j=1",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=2",
    "i=1 j=3",
    "i=0 j=2",
    "i=0 j=3",
    "stripe",
    "i=3 j=0",
    "i=3 j=1",
    "i=2 j=0",
    "i=2 j=1",
    "i=3 j=2",
    "i=3 j=3",
    "i=2 j=2",
    "i=2 j=3",
    "i=1 j=0",
    "i=1 j=1",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=2",
    "i=1 j=3",
    "i=0 j=2",
    "i=0 j=3",
    "nested",
    "j=3 i=3",
    "j=3 i=2",
    "j=2 i=3",
    "j=2 i=2",
    "j=3 i=1",
    "j=3 i=0",
    "j=2 i=1",
    "j=2 i=0",
    "j=1 i=3",
    "j=1 i=2",
    "j=0 i=3",
    "j=0 i=2",
    "j=1 i=1",
    "j=1 i=0",
    "j=0 i=1",
    "j=0 i=0",
    "done",
]
