# Translated to Julia from openmp/runtime/test/transform/flatten/mixed-sign.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function flatten(n::Cint)
    @pragma "omp flatten depth(2)" for i in range(Csize_t(0), length = n % Csize_t)
        for j in 0:n-1
            push!(output, "i=$i j=$j")
        end
    end
end

function main()
    push!(output, "n2-begin")
    flatten(Cint(2))
    push!(output, "n2-end")

    push!(output, "n0-begin")
    flatten(Cint(0))
    push!(output, "n0-end")

    push!(output, "nneg-begin")
    flatten(Cint(-2))
    push!(output, "nneg-end")
end

main()
@test output == [
    "n2-begin",
    "i=0 j=0",
    "i=0 j=1",
    "i=1 j=0",
    "i=1 j=1",
    "n2-end",
    "n0-begin",
    "n0-end",
    "nneg-begin",
    "nneg-end",
]
