# Translated to Julia from openmp/runtime/test/transform/flatten/overflow-empty.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

Count::Int = 0

function flatten(Lower::Cint, Upper::Cint)
    @pragma "omp flatten" for i in Lower:Upper-1
        for j in 0:1
            global Count += 1
        end
    end
end

function main()
    # The trip-count expression may overflow or wrap for these bounds. The
    # original loop condition is false, so flatten must not evaluate that count
    # and must execute no iterations.
    flatten(typemax(Cint), typemin(Cint))
    push!(output, "count=$Count")
end

main()
@test output == [
    "count=0",
]
