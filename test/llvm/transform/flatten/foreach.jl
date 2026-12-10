# Translated to Julia from openmp/runtime/test/transform/flatten/foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")
    outer = [10, 20]
    inner = [1, 2, 3]
    @pragma "omp flatten" for a in outer
        for b in inner
            push!(output, "a=$a b=$b")
        end
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "a=10 b=1",
    "a=10 b=2",
    "a=10 b=3",
    "a=20 b=1",
    "a=20 b=2",
    "a=20 b=3",
    "done",
]
