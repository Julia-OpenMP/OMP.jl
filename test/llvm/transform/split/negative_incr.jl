# Translated to Julia from openmp/runtime/test/transform/split/negative_incr.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp split counts(1, omp_fill, 1)" for i in 5:-1:0
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=5",
    "i=4",
    "i=3",
    "i=2",
    "i=1",
    "i=0",
    "done",
]
