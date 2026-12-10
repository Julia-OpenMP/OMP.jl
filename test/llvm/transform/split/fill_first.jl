# Translated to Julia from openmp/runtime/test/transform/split/fill_first.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp split counts(omp_fill, 2)" for i in 0:6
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
    "i=5",
    "i=6",
    "done",
]
