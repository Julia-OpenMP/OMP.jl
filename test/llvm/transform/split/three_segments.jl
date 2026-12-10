# Translated to Julia from openmp/runtime/test/transform/split/three_segments.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp split counts(2, 2, omp_fill)" for i in 0:9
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
    "i=7",
    "i=8",
    "i=9",
    "done",
]
