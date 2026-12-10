# Translated to Julia from openmp/runtime/test/transform/split/trip_one.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Tiny trip counts: trip=1 with counts(1, omp_fill) and trip=0.
using OMP, Test

const output = String[]

function main()
    n = 1
    push!(output, "trip1")
    @pragma "omp split counts(1, omp_fill)" for i in 0:n-1
        push!(output, "i=$i")
    end
    push!(output, "end1")

    n = 0
    push!(output, "trip0")
    @pragma "omp split counts(omp_fill)" for i in 0:n-1
        push!(output, "i=$i")
    end
    push!(output, "end0")
end

main()
@test output == [
    "trip1",
    "i=0",
    "end1",
    "trip0",
    "end0",
]
