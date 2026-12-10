# Translated to Julia from openmp/runtime/test/transform/unroll/heuristic_do.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test checks lowering of OpenMP unroll directive
using OMP, Test

const output = String[]

function main()
    push!(output, "do")

    @pragma "omp unroll" for i in 7:3:18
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
