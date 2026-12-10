# Translated to Julia from tests/directive/target/omp_target_axpy.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Iterative blocked AXPY (y <- alpha*x + y) offloaded to all available devices
# using ONLY standard OpenMP directives -- no taskgraph, no access clause.  It is
# the taskgraph-free analogue of xkomp++/taskgraph/omp_taskgraph_axpy.cc:
# `target ... nowait depend(...)` turns each offload op into a task, a per-device
# scalar token serializes that device's H2D / kernels / D2H pipeline, distinct
# devices run concurrently, and `taskwait` joins before the host reads back.
#
# After ITERS kernel passes the host y must equal yinit + ITERS*alpha*x.
using OMP, Test
include("../../common.h.jl")

const BS = 64
const ITERS = 3

function main()
    ndevices = omp_get_num_devices()
    if ndevices < 1
        TEST_PASS()
        return
    end

    size = BS * ndevices   # divides evenly
    alpha = 0.7f0

    x = Vector{Float32}(undef, size)
    y = Vector{Float32}(undef, size)
    yinit = Vector{Float32}(undef, size)
    dep = Vector{Cchar}(undef, ndevices)   # per-device dep tokens
    for i in 0:size-1
        x[i+1] = Float32(i) + 0.1f0
        y[i+1] = Float32(i) + 1.0f0
        yinit[i+1] = y[i+1]
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            # allocate a device replica for each block
            for d in 0:ndevices-1
                @pragma "omp target enter data map(alloc: x[d*BS+1:(d+1)*BS]) device(d)"
                @pragma "omp target enter data map(alloc: y[d*BS+1:(d+1)*BS]) device(d)"
            end

            # async pipeline per device, all ordered through dep[d]:
            #   H2D(x) -> H2D(y) -> ITERS x kernel -> D2H(y)
            for d in 0:ndevices-1
                j = d * BS

                @pragma "omp target update to(x[j+1:j+BS]) device(d) depend(out: dep[d+1]) nowait"
                @pragma "omp target update to(y[j+1:j+BS]) device(d) depend(out: dep[d+1]) nowait"

                for it in 0:ITERS-1
                    @pragma "omp target teams distribute parallel for device(d) depend(out: dep[d+1]) nowait firstprivate(alpha, j)" for i in 0:BS-1
                        y[i+j+1] = alpha * x[i+j+1] + y[i+j+1]
                    end
                end

                @pragma "omp target update from(y[j+1:j+BS]) device(d) depend(out: dep[d+1]) nowait"
            end

            # join the asynchronous pipelines of every device
            @pragma "omp taskwait"

            for d in 0:ndevices-1
                @pragma "omp target exit data map(release: x[d*BS+1:(d+1)*BS]) device(d)"
                @pragma "omp target exit data map(release: y[d*BS+1:(d+1)*BS]) device(d)"
            end
        end
    end

    for i in 0:size-1
        @CHECK_NEAR(y[i+1], yinit[i+1] + ITERS * alpha * x[i+1], 1e-3)
    end

    TEST_PASS()
end

main()
