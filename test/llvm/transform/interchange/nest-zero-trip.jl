# Translated to Julia from openmp/runtime/test/transform/interchange/nest-zero-trip.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function interchange(n, m)
    i, j = 77, 111
    @pragma "omp interchange permutation(2, 1)" for outer i in 0:n-1
        for outer j in 0:m-1
        end
    end
    push!(output, "interchange n=$n m=$m: i=$i j=$j")
end

function main()
    interchange(0, 5)
    interchange(6, 0)
    interchange(6, 5)
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "interchange n=0 m=5: i=77 j=111",
    "interchange n=6 m=0: i=5 j=111",
    "interchange n=6 m=5: i=5 j=4",
]
