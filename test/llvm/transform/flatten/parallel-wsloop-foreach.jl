# Translated to Julia from openmp/runtime/test/transform/flatten/parallel-wsloop-foreach.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

const NThreads = 2
const MaxIters = 4

function dump(Tag, Count, Pairs)
    push!(output, Tag)
    for T in 0:NThreads-1
        push!(output, "tid=$T count=$(Count[T+1])")
        for K in 0:Count[T+1]-1
            push!(output, "tid=$T i=$(Pairs[T+1, K+1, 1]) j=$(Pairs[T+1, K+1, 2])")
        end
    end
end

function main()
    Is = [0, 1]
    Js = [0, 1]
    Count = zeros(Int, NThreads)
    Pairs = Array{Int}(undef, NThreads, MaxIters, 2)

    @pragma "omp parallel for schedule(static, 1) num_threads(2)" @pragma "omp flatten" for i in Is
        for j in Js
            T = omp_get_thread_num()
            C = Count[T+1]
            Count[T+1] += 1
            Pairs[T+1, C+1, 1] = i
            Pairs[T+1, C+1, 2] = j
        end
    end
    dump("with-flatten", Count, Pairs)
end

main()
@test output == [
    # The flattened range-based product has four iterations. Static scheduling
    # gives each thread alternating logical iterations.
    "with-flatten",
    "tid=0 count=2",
    "tid=0 i=0 j=0",
    "tid=0 i=1 j=0",
    "tid=1 count=2",
    "tid=1 i=0 j=1",
    "tid=1 i=1 j=1",
]
