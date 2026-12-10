# Translated to Julia from openmp/runtime/test/transform/unroll/factor_intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp unroll partial(2)" for i in 7:3:18
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7",
    "i=10",
    "i=13",
    "i=16",
    "done",
]
