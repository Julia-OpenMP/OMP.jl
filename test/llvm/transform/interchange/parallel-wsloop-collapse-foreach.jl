# Translated to Julia from openmp/runtime/test/transform/interchange/parallel-wsloop-collapse-foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    # Reporter (C++ range of 0, 1, 2 logging its member calls) -> Vector: only the values are checked
    @pragma "omp parallel for collapse(3) num_threads(1)" for i in 0:1
        @pragma "omp interchange" for v in [0, 1, 2]
            for w in [0, 1, 2]
                for k in 0:1
                    push!(output, "i=$i v=$v w=$w k=$k")
                end
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0 v=0 w=0 k=0",
    "i=0 v=0 w=0 k=1",
    "i=0 v=1 w=0 k=0",
    "i=0 v=1 w=0 k=1",
    "i=0 v=2 w=0 k=0",
    "i=0 v=2 w=0 k=1",
    "i=0 v=0 w=1 k=0",
    "i=0 v=0 w=1 k=1",
    "i=0 v=1 w=1 k=0",
    "i=0 v=1 w=1 k=1",
    "i=0 v=2 w=1 k=0",
    "i=0 v=2 w=1 k=1",
    "i=0 v=0 w=2 k=0",
    "i=0 v=0 w=2 k=1",
    "i=0 v=1 w=2 k=0",
    "i=0 v=1 w=2 k=1",
    "i=0 v=2 w=2 k=0",
    "i=0 v=2 w=2 k=1",
    "i=1 v=0 w=0 k=0",
    "i=1 v=0 w=0 k=1",
    "i=1 v=1 w=0 k=0",
    "i=1 v=1 w=0 k=1",
    "i=1 v=2 w=0 k=0",
    "i=1 v=2 w=0 k=1",
    "i=1 v=0 w=1 k=0",
    "i=1 v=0 w=1 k=1",
    "i=1 v=1 w=1 k=0",
    "i=1 v=1 w=1 k=1",
    "i=1 v=2 w=1 k=0",
    "i=1 v=2 w=1 k=1",
    "i=1 v=0 w=2 k=0",
    "i=1 v=0 w=2 k=1",
    "i=1 v=1 w=2 k=0",
    "i=1 v=1 w=2 k=1",
    "i=1 v=2 w=2 k=0",
    "i=1 v=2 w=2 k=1",
    "done",
]
