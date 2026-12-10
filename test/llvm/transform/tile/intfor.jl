# Translated to Julia from openmp/runtime/test/transform/tile/intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

# TODO: The OpenMP specification explicitly does not define when and how often
# expressions in the clause are evaluated. Currently Clang evaluates it again
# whenever needed, but function calls in clauses are not common. A better
# implementation would evaluate it just once and reuse the result.
function tilesize(i)
    push!(output, "tilesize($i)")
    return 3
end

function main()
    push!(output, "do")
    @pragma "omp tile sizes(tilesize(1), tilesize(2))" for i in 7:3:18
        for j in 7:3:19
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
# when and how often the sizes are evaluated is unspecified (see the TODO): not checked
@test filter(!startswith("tilesize"), output) == [
    "do",
    "i=7 j=7",
    "i=7 j=10",
    "i=7 j=13",
    "i=10 j=7",
    "i=10 j=10",
    "i=10 j=13",
    "i=13 j=7",
    "i=13 j=10",
    "i=13 j=13",
    "i=7 j=16",
    "i=7 j=19",
    "i=10 j=16",
    "i=10 j=19",
    "i=13 j=16",
    "i=13 j=19",
    "i=16 j=7",
    "i=16 j=10",
    "i=16 j=13",
    "i=16 j=16",
    "i=16 j=19",
    "done",
]
