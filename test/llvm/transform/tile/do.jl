# Translated to Julia from openmp/runtime/test/transform/tile/do.F90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test checks lowering of the OpenMP tile directive
# It is done 3 times corresponding to every possible fraction of the last
# iteration before passing beyond UB.
using OMP, Test

const output = String[]

function main(UB)
    push!(output, "do")

    @pragma "omp tile sizes(2)" for i in 7:3:UB
        push!(output, "i=$i")
    end

    push!(output, "done")
end

for UB in (16, 17, 18)
    empty!(output)
    main(UB)
    @test output == [
        "do",
        "i=7",
        "i=10",
        "i=13",
        "i=16",
        "done",
    ]
end
