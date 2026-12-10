# Translated to Julia from openmp/runtime/test/transform/split/parallel-split-intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp parallel num_threads(1)" begin
        @pragma "omp split counts(2, omp_fill, 2)" for i in 0:7
            push!(output, "i=$i")
        end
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
    "done",
]
