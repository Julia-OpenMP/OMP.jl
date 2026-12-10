# Translated to Julia from openmp/runtime/test/transform/flatten/reverse-on-flatten.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp reverse" @pragma "omp flatten" for i in 0:1
        for j in 0:1
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    # Reverse consumes the single loop produced by flatten, so the product
    # space is visited in reverse.
    "do",
    "i=1 j=1",
    "i=1 j=0",
    "i=0 j=1",
    "i=0 j=0",
    "done",
]
