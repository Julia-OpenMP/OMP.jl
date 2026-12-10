# Translated to Julia from openmp/runtime/test/transform/flatten/floating-bounds.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    count = 0

    @pragma "omp flatten" for i in 0:1
        for j in 0.0:1
            count += 1
        end
    end
    push!(output, "floating-init=$count")

    count = 0
    @pragma "omp flatten" for i in 0:1
        for j in 0:2.0-1
            count += 1
        end
    end
    push!(output, "floating-bound=$count")
end

main()
@test output == [
    "floating-init=4",
    "floating-bound=4",
]
