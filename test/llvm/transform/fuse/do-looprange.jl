# Translated to Julia from openmp/runtime/test/transform/fuse/do-looprange.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")

    @pragma "omp fuse looprange(2, 2)" begin
        for i in 5:5:25
            push!(output, "i=$i")
        end
        for j in 10:10:100
            push!(output, "j=$j")
        end
        for k in 10:-1:0
            push!(output, "k=$k")
        end
        for u in 5:5:25
            push!(output, "u=$u")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=5",
    "i=10",
    "i=15",
    "i=20",
    "i=25",
    "j=10",
    "k=10",
    "j=20",
    "k=9",
    "j=30",
    "k=8",
    "j=40",
    "k=7",
    "j=50",
    "k=6",
    "j=60",
    "k=5",
    "j=70",
    "k=4",
    "j=80",
    "k=3",
    "j=90",
    "k=2",
    "j=100",
    "k=1",
    "k=0",
    "u=5",
    "u=10",
    "u=15",
    "u=20",
    "u=25",
    "done",
]
