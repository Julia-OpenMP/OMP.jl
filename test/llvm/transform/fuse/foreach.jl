# Translated to Julia from openmp/runtime/test/transform/fuse/foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    # Reporter (C++ range of 0, 1, 2 logging its member calls) -> Vector: only the values are checked
    @pragma "omp fuse" begin
        for v in [0, 1, 2]
            push!(output, "v=$v")
        end
        for vv in [0, 1, 2]
            push!(output, "vv=$vv")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "v=0",
    "vv=0",
    "v=1",
    "vv=1",
    "v=2",
    "vv=2",
    "done",
]
