# Translated to Julia from openmp/runtime/test/transform/tile/tile-reverse.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# tile restores the variables of a reverse it consumes, and leaves an inner
# one untouched when the enclosing loop has no iterations.
using OMP, Test

const output = String[]

function test_tile_reverse()
    i = -1
    @pragma "omp tile sizes(2)" @pragma "omp reverse" for outer i in 0:4
    end
    push!(output, "tile_reverse: i=$i")
end

function test_tile_nested_reverse(n)
    i, j = 77, 111
    @pragma "omp tile sizes(2, 3)" for outer i in 0:n-1
        @pragma "omp reverse" for outer j in 0:4
        end
    end
    push!(output, "tile_nested_reverse n=$n: i=$i j=$j")
end

function main()
    test_tile_reverse()
    test_tile_nested_reverse(4)
    test_tile_nested_reverse(0)
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "tile_reverse: i=4",
    "tile_nested_reverse n=4: i=3 j=4",
    "tile_nested_reverse n=0: i=77 j=111",
]
