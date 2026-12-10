# Translated to Julia from openmp/runtime/test/transform/split/nonconstant_incr.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    n = 19
    c = 3
    push!(output, "do")
    @pragma "omp split counts(1, omp_fill, 1)" for i in 7:c:n-1
        push!(output, "i=$i")
    end
    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7",
    "i=10",
    "i=13",
    "i=16",
    "done",
]
