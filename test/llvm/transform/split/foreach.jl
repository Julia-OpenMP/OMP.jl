# Translated to Julia from openmp/runtime/test/transform/split/foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    v = [10, 20, 30, 40, 50, 60]
    push!(output, "do")
    @pragma "omp split counts(2, omp_fill)" for x in v
        push!(output, "x=$x")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "x=10",
    "x=20",
    "x=30",
    "x=40",
    "x=50",
    "x=60",
    "done",
]
