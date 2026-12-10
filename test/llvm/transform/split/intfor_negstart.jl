# Translated to Julia from openmp/runtime/test/transform/split/intfor_negstart.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    n = 8
    push!(output, "do")
    @pragma "omp split counts(1, omp_fill, 1)" for i in -1:n
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=-1",
    "i=0",
    "i=1",
    "i=2",
    "i=3",
    "i=4",
    "i=5",
    "i=6",
    "i=7",
    "i=8",
    "done",
]
