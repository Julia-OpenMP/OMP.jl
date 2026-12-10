# Translated to Julia from openmp/runtime/test/transform/tile/do_2d_varsizes.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test checks lowering of OpenMP tile directive
using OMP, Test

const output = String[]

function main()
    kernel(7, 17, 3, 2)
    kernel(7, 17, 3, 3)
end

function kernel(lb, ub, step, ts)
    push!(output, "do")

    @pragma "omp tile sizes(ts, ts)" for i in lb:step:ub
        for j in 0:2
            push!(output, "i=$i j=$j")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=7 j=0",
    "i=7 j=1",
    "i=10 j=0",
    "i=10 j=1",
    "i=7 j=2",
    "i=10 j=2",
    "i=13 j=0",
    "i=13 j=1",
    "i=16 j=0",
    "i=16 j=1",
    "i=13 j=2",
    "i=16 j=2",
    "done",
    "do",
    "i=7 j=0",
    "i=7 j=1",
    "i=7 j=2",
    "i=10 j=0",
    "i=10 j=1",
    "i=10 j=2",
    "i=13 j=0",
    "i=13 j=1",
    "i=13 j=2",
    "i=16 j=0",
    "i=16 j=1",
    "i=16 j=2",
    "done",
]
