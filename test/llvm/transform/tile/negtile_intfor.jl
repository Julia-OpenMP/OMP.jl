# Translated to Julia from openmp/runtime/test/transform/tile/negtile_intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

tilesize::Int = -2

function main()
    push!(output, "do")
    @pragma "omp tile sizes(tilesize, tilesize)" for i in 7:3:18
        for j in 7:3:19
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7 j=7",
    "i=7 j=10",
    "i=7 j=13",
    "i=7 j=16",
    "i=7 j=19",
    "i=10 j=7",
    "i=10 j=10",
    "i=10 j=13",
    "i=10 j=16",
    "i=10 j=19",
    "i=13 j=7",
    "i=13 j=10",
    "i=13 j=13",
    "i=13 j=16",
    "i=13 j=19",
    "i=16 j=7",
    "i=16 j=10",
    "i=16 j=13",
    "i=16 j=16",
    "i=16 j=19",
    "done",
]
