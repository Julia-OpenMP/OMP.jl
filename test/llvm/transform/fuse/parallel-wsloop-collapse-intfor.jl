# Translated to Julia from openmp/runtime/test/transform/fuse/parallel-wsloop-collapse-intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    @pragma "omp parallel for collapse(2) num_threads(1)" for i in 0:2
        @pragma "omp fuse" begin
            for j in 0:2
                push!(output, "i=$i j=$j")
            end
            for k in 0:2
                push!(output, "i=$i k=$k")
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0 j=0",
    "i=0 k=0",
    "i=0 j=1",
    "i=0 k=1",
    "i=0 j=2",
    "i=0 k=2",
    "i=1 j=0",
    "i=1 k=0",
    "i=1 j=1",
    "i=1 k=1",
    "i=1 j=2",
    "i=1 k=2",
    "i=2 j=0",
    "i=2 k=0",
    "i=2 j=1",
    "i=2 k=1",
    "i=2 j=2",
    "i=2 k=2",
    "done",
]
