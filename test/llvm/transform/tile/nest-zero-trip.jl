# Translated to Julia from openmp/runtime/test/transform/tile/nest-zero-trip.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# After tile/stripe of a loop nest, each loop variable must hold the value it
# would have without the directive (OpenMP 6.0). An inner loop variable is
# only assigned if every enclosing loop has iterations.
using OMP, Test

const output = String[]

function tile(n, m)
    i, j = 77, 111
    @pragma "omp tile sizes(2, 3)" for outer i in 0:n-1
        for outer j in 0:m-1
        end
    end
    push!(output, "tile n=$n m=$m: i=$i j=$j")
end

function stripe(n, m)
    i, j = 77, 111
    @pragma "omp stripe sizes(2, 3)" for outer i in 0:n-1
        for outer j in 0:m-1
        end
    end
    push!(output, "stripe n=$n m=$m: i=$i j=$j")
end

function main()
    # Outer loop never runs: j untouched.
    tile(0, 5)
    # Inner loop never runs: j untouched.
    tile(6, 0)
    # All loops run: last values.
    tile(6, 5)
    stripe(0, 5)
    stripe(6, 0)
    stripe(6, 5)
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "tile n=0 m=5: i=77 j=111",
    "tile n=6 m=0: i=5 j=111",
    "tile n=6 m=5: i=5 j=4",
    "stripe n=0 m=5: i=77 j=111",
    "stripe n=6 m=0: i=5 j=111",
    "stripe n=6 m=5: i=5 j=4",
]
