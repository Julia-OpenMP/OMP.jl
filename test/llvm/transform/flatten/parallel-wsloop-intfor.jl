# Translated to Julia from openmp/runtime/test/transform/flatten/parallel-wsloop-intfor.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Flatten changes which iterations a worksharing loop assigns to which
# thread. With schedule(static,1) and two threads:
#   * without flatten, the outer loop (2 iterations) is distributed
#   * with flatten, the product space (4 iterations) is distributed
# Results are printed per thread after the parallel region so FileCheck
# is not racy.
using OMP, Test

const output = String[]

const NThreads = 2
const MaxIters = 4

function dump(tag, count, pairs)
    push!(output, tag)
    for t in 0:NThreads-1
        push!(output, "tid=$t count=$(count[t+1])")
        for k in 0:count[t+1]-1
            push!(output, "tid=$t i=$(pairs[t+1, k+1, 1]) j=$(pairs[t+1, k+1, 2])")
        end
    end
end

function main()
    count = Vector{Int}(undef, NThreads)
    pairs = Array{Int}(undef, NThreads, MaxIters, 2)

    count[1] = count[2] = 0
    @pragma "omp parallel for schedule(static, 1) num_threads(2)" @pragma "omp flatten" for i in 0:1
        for j in 0:1
            t = omp_get_thread_num()
            c = count[t+1]
            count[t+1] += 1
            pairs[t+1, c+1, 1] = i
            pairs[t+1, c+1, 2] = j
        end
    end
    dump("with-flatten", count, pairs)

    count[1] = count[2] = 0
    @pragma "omp parallel for schedule(static, 1) num_threads(2)" for i in 0:1
        for j in 0:1
            t = omp_get_thread_num()
            c = count[t+1]
            count[t+1] += 1
            pairs[t+1, c+1, 1] = i
            pairs[t+1, c+1, 2] = j
        end
    end
    dump("without-flatten", count, pairs)
end

main()
@test output == [
    # Flattened product space has 4 iterations; static,1 with 2 threads gives
    # each thread 2 chunks: (0,0)+(1,0) and (0,1)+(1,1).
    "with-flatten",
    "tid=0 count=2",
    "tid=0 i=0 j=0",
    "tid=0 i=1 j=0",
    "tid=1 count=2",
    "tid=1 i=0 j=1",
    "tid=1 i=1 j=1",
    # Without flatten the outer loop has 2 iterations, so each thread gets one
    # value of i and both j.
    "without-flatten",
    "tid=0 count=2",
    "tid=0 i=0 j=0",
    "tid=0 i=0 j=1",
    "tid=1 count=2",
    "tid=1 i=1 j=0",
    "tid=1 i=1 j=1",
]
