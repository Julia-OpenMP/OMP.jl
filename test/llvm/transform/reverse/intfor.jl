# Translated to Julia from openmp/runtime/test/transform/reverse/intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp reverse" for i in 7:3:18
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=16",
    "i=13",
    "i=10",
    "i=7",
    "done",
]
