# Translated to Julia from openmp/runtime/test/transform/flatten/empty.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

# The bounds are runtime values so that an empty iteration space does not
# trigger a compile-time division-by-zero diagnostic for the (never executed)
# induction-variable recovery.
function flatten(n, m)
    @pragma "omp flatten" for i in 0:n-1
        for j in 0:m-1
            push!(output, "i=$i j=$j")
        end
    end
end

function main()
    push!(output, "empty-inner-begin")
    flatten(3, 0)
    push!(output, "empty-inner-end")

    push!(output, "empty-outer-begin")
    flatten(0, 3)
    push!(output, "empty-outer-end")

    push!(output, "single-begin")
    flatten(1, 1)
    push!(output, "single-end")

    push!(output, "neg-outer-begin")
    @pragma "omp flatten" for i in 0:-2
        for j in 0:2
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "neg-outer-end")

    # Two empty loops must not run: unclamped trip counts are both -1, and
    # (-1)*(-1) would otherwise flatten to a single iteration.
    push!(output, "neg-both-begin")
    @pragma "omp flatten" for i in 0:-2
        for j in 0:-2
            push!(output, "i=$i j=$j")
        end
    end
    push!(output, "neg-both-end")

    push!(output, "neg-both-runtime-begin")
    flatten(-1, -1)
    push!(output, "neg-both-runtime-end")

    push!(output, "neg-both-runtime-5-3-begin")
    flatten(-5, -3)
    push!(output, "neg-both-runtime-5-3-end")
end

main()
@test output == [
    "empty-inner-begin",
    "empty-inner-end",
    "empty-outer-begin",
    "empty-outer-end",
    "single-begin",
    "i=0 j=0",
    "single-end",
    "neg-outer-begin",
    "neg-outer-end",
    "neg-both-begin",
    "neg-both-end",
    "neg-both-runtime-begin",
    "neg-both-runtime-end",
    "neg-both-runtime-5-3-begin",
    "neg-both-runtime-5-3-end",
]
