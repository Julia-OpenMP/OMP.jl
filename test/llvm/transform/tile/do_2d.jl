# Translated to Julia from openmp/runtime/test/transform/tile/do_2d.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test checks lowering of OpenMP tile directive
using OMP, Test

const output = String[]

function main()
    push!(output, "do")

    @pragma "omp tile sizes(2, 3)" for i in 7:3:16
        for j in 0:4
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "do",
    # complete tile
    "i=7 j=0",
    "i=7 j=1",
    "i=7 j=2",
    "i=10 j=0",
    "i=10 j=1",
    "i=10 j=2",
    # partial tile
    "i=7 j=3",
    "i=7 j=4",
    "i=10 j=3",
    "i=10 j=4",
    # complete tile
    "i=13 j=0",
    "i=13 j=1",
    "i=13 j=2",
    "i=16 j=0",
    "i=16 j=1",
    "i=16 j=2",
    # partial tile
    "i=13 j=3",
    "i=13 j=4",
    "i=16 j=3",
    "i=16 j=4",
    "done",
]
