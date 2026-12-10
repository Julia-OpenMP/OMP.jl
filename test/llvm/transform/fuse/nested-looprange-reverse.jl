# Translated to Julia from openmp/runtime/test/transform/fuse/nested-looprange-reverse.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Nested fuse where the inner looprange fuse leaves a reversed loop out of
# range. After the construct, each loop variable must hold its loop-exit
# value (OpenMP 6.0).
using OMP, Test

const output = String[]

function main()
    i, j, k, l = -1, -1, -1, -1
    @pragma "omp fuse" begin
        @pragma "omp fuse looprange(1, 2)" begin
            for outer i in 0:9
            end
            for outer j in 0:14
            end
            @pragma "omp reverse" for outer k in 0:4
            end
        end
        for outer l in 0:3
        end
    end
    push!(output, "i=$i j=$j k=$k l=$l")
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "i=9 j=14 k=4 l=3",
]
