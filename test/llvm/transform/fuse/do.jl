# Translated to Julia from openmp/runtime/test/transform/fuse/do.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    push!(output, "do")

    @pragma "omp fuse" begin
        for i in 5:5:25
            push!(output, "i=$i")
        end
        for j in 10:10:100
            push!(output, "j=$j")
        end
        for k in 10:-1:0
            push!(output, "k=$k")
        end
    end

    push!(output, "done")
end

main()
@test output == [
    "do",
    "i=5",
    "j=10",
    "k=10",
    "i=10",
    "j=20",
    "k=9",
    "i=15",
    "j=30",
    "k=8",
    "i=20",
    "j=40",
    "k=7",
    "i=25",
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
    "done",
]
