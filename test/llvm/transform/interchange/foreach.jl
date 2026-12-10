# Translated to Julia from openmp/runtime/test/transform/interchange/foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    # Reporter (C++ range of 0, 1, 2 logging its member calls) -> Vector: only the values are checked
    @pragma "omp interchange" for v in [0, 1, 2]
        for w in [0, 1, 2]
            push!(output, "v=$v w=$w")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "v=0 w=0",
    "v=1 w=0",
    "v=2 w=0",
    "v=0 w=1",
    "v=1 w=1",
    "v=2 w=1",
    "v=0 w=2",
    "v=1 w=2",
    "v=2 w=2",
    "done",
]
