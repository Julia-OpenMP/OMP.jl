# Translated to Julia from openmp/runtime/test/transform/flatten/nest-zero-trip.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# After flatten of a loop nest, each loop variable must hold the value it
# would have without the directive. An inner loop variable is only assigned
# if every enclosing loop has iterations.
using OMP, Test

const output = String[]

function flatten(n, m)
    i, j = 77, 111
    @pragma "omp flatten" for outer i in 0:n-1
        for outer j in 0:m-1
        end
    end
    push!(output, "flatten n=$n m=$m: i=$i j=$j")
end

function main()
    # Outer loop never runs: j untouched.
    flatten(0, 5)
    # Inner loop never runs: j untouched.
    flatten(6, 0)
    # All loops run: last values.
    flatten(6, 5)
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "flatten n=0 m=5: i=77 j=111",
    "flatten n=6 m=0: i=5 j=111",
    "flatten n=6 m=5: i=5 j=4",
]
