# Translated to Julia from openmp/runtime/test/transform/interchange/intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp interchange" for i in 7:3:16
        for j in 8:3:17
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7 j=8",
    "i=10 j=8",
    "i=13 j=8",
    "i=16 j=8",
    "i=7 j=11",
    "i=10 j=11",
    "i=13 j=11",
    "i=16 j=11",
    "i=7 j=14",
    "i=10 j=14",
    "i=13 j=14",
    "i=16 j=14",
    "i=7 j=17",
    "i=10 j=17",
    "i=13 j=17",
    "i=16 j=17",
    "done",
]
