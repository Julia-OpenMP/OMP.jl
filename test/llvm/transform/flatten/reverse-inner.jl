# Translated to Julia from openmp/runtime/test/transform/flatten/reverse-inner.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# A loop transformation consumed by flatten: the variable of the transformed
# loop must hold its loop-exit value after the construct, as without the
# directive.
using OMP, Test

const output = String[]

function main()
    i, j = -1, -1
    @pragma "omp flatten" for outer i in 0:3
        @pragma "omp reverse" for outer j in 0:4
        end
    end
    push!(output, "flatten_reverse_inner: i=$i j=$j")
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "flatten_reverse_inner: i=3 j=4",
]
