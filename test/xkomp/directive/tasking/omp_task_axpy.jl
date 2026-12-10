# Translated to Julia from tests/directive/tasking/omp_task_axpy.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Iterative blocked AXPY (y <- alpha*x + y) computed with standard OpenMP tasks
# and dependences.  The array is split into NB blocks; each block is updated by
# one task per iteration, and successive iterations of the same block are chained
# through `depend(out: y[block])` (a per-block dependence).  Different blocks
# are independent and run concurrently.  After ITERS passes the result must be
# y == yinit + ITERS*alpha*x.
#
# This is the plain-tasking analogue of the taskgraph/target axpy tests.
using OMP, Test
include("../../common.h.jl")

const NB = 8
const BS = 64
const N = NB * BS
const ITERS = 5
const ALPHA = 0.7f0

const x = zeros(Float32, N)
const y = zeros(Float32, N)
const yinit = zeros(Float32, N)

function main()
    for i in 0:N-1
        x[i+1] = Float32(i) + 0.1f0
        y[i+1] = Float32(i) + 1.0f0
        yinit[i+1] = y[i+1]
    end

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            for it in 0:ITERS-1
                for b in 0:NB-1
                    j = b * BS
                    # depends (out) on this block => chains with the same block's
                    # task from the previous iteration; blocks stay independent
                    # (out, not inout: identical for OpenMP dependence computation)
                    @pragma "omp task depend(out: y[j+1]) firstprivate(j) shared(x, y) default(none)" for i in 0:BS-1
                        y[i+j+1] = ALPHA * x[i+j+1] + y[i+j+1]
                    end
                end
            end
            @pragma "omp taskwait"
        end
    end

    for i in 0:N-1
        @CHECK_NEAR(y[i+1], yinit[i+1] + ITERS * ALPHA * x[i+1], 1e-3)
    end

    TEST_PASS()
end

main()
