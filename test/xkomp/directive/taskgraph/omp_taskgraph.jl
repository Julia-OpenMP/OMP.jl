# Translated to Julia from tests/directive/taskgraph/omp_taskgraph.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

const NB = 8
const ITERS = 5

function main()
    v = Vector{Int}(undef, NB)
    for b in 0:NB-1
        v[b+1] = b
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            # Encounter the same taskgraph id ITERS times: the runtime records it
            # on the first encounter and replays it on the following ones.  Each
            # pass applies every task body exactly once.
            for it in 0:ITERS-1
                @pragma "omp taskgraph graph_id(0)" begin
                    for b in 0:NB-1
                        @pragma "omp task depend(out: v[b+1]) firstprivate(b) shared(v) default(none)" v[b+1] += 1
                    end
                end
            end
        end
    end

    for b in 0:NB-1
        @CHECK_EQ(v[b+1], b + ITERS)
    end

    TEST_PASS()
end

main()
