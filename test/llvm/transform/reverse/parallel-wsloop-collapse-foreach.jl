# Translated to Julia from openmp/runtime/test/transform/reverse/parallel-wsloop-collapse-foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    # Reporter (C++ range of 0, 1, 2 logging its member calls) -> Vector: only the values are checked
    @pragma "omp parallel for collapse(3) num_threads(1)" for i in 0:2
        @pragma "omp reverse" for v in [0, 1, 2]
            for k in 0:2
                push!(output, "i=$i j=$v k=$k")
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0 j=2 k=0",
    "i=0 j=2 k=1",
    "i=0 j=2 k=2",
    "i=0 j=1 k=0",
    "i=0 j=1 k=1",
    "i=0 j=1 k=2",
    "i=0 j=0 k=0",
    "i=0 j=0 k=1",
    "i=0 j=0 k=2",
    "i=1 j=2 k=0",
    "i=1 j=2 k=1",
    "i=1 j=2 k=2",
    "i=1 j=1 k=0",
    "i=1 j=1 k=1",
    "i=1 j=1 k=2",
    "i=1 j=0 k=0",
    "i=1 j=0 k=1",
    "i=1 j=0 k=2",
    "i=2 j=2 k=0",
    "i=2 j=2 k=1",
    "i=2 j=2 k=2",
    "i=2 j=1 k=0",
    "i=2 j=1 k=1",
    "i=2 j=1 k=2",
    "i=2 j=0 k=0",
    "i=2 j=0 k=1",
    "i=2 j=0 k=2",
    "done",
]
