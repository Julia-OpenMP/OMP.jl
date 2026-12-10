# Translated to Julia from openmp/runtime/test/transform/flatten/intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp flatten" for i in 5:2:10
        for j in 1:2:6
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    # The flattened loop visits the original iteration space in the original
    # (row-major) order: for each outer iteration the inner loop runs fully.
    "do",
    "i=5 j=1",
    "i=5 j=3",
    "i=5 j=5",
    "i=7 j=1",
    "i=7 j=3",
    "i=7 j=5",
    "i=9 j=1",
    "i=9 j=3",
    "i=9 j=5",
    "done",
]
