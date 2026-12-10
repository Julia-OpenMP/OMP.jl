# Translated to Julia from openmp/runtime/test/transform/split/leq_bound.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    n = 4
    push!(output, "do")
    @pragma "omp split counts(2, omp_fill)" for i in 0:n
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0",
    "i=1",
    "i=2",
    "i=3",
    "i=4",
    "done",
]
