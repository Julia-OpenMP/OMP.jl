# Translated to Julia from openmp/runtime/test/transform/fuse/parallel-wsloop-collapse-foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    # Reporter (C++ range of 0, 1, 2 logging its member calls) -> Vector: only the values are checked
    @pragma "omp parallel for collapse(2) num_threads(1)" for i in 0:2
        @pragma "omp fuse" begin
            for v in [0, 1, 2]
                push!(output, "i=$i v=$v")
            end
            for vv in 0:2
                push!(output, "i=$i vv=$vv")
            end
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=0 v=0",
    "i=0 vv=0",
    "i=0 v=1",
    "i=0 vv=1",
    "i=0 v=2",
    "i=0 vv=2",
    "i=1 v=0",
    "i=1 vv=0",
    "i=1 v=1",
    "i=1 vv=1",
    "i=1 v=2",
    "i=1 vv=2",
    "i=2 v=0",
    "i=2 vv=0",
    "i=2 v=1",
    "i=2 vv=1",
    "i=2 v=2",
    "i=2 vv=2",
    "done",
]
