# Translated to Julia from tests/directive/target/omp_target_axpy_deps.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Same idea as omp_target_axpy.cc, but the H2D -> kernel -> D2H ordering is
# expressed with dependences over the actual arrays (the idiomatic standard
# OpenMP style) rather than a dedicated per-device token:
#
#   update to(x)   depend(out: x)
#   update to(y)   depend(out: y)
#   kernel         depend(in: x) depend(out: y)   (runs after both H2D)
#   update from(y) depend(in: y)                     (runs after the kernel)
#
# One AXPY pass (y <- alpha*x + y); distinct device blocks are independent.
using OMP, Test
include("../../common.h.jl")

const BS = 64

function main()
    ndevices = omp_get_num_devices()
    if ndevices < 1
        TEST_PASS()
        return
    end

    size = BS * ndevices
    alpha = 0.7f0

    x = Vector{Float32}(undef, size)
    y = Vector{Float32}(undef, size)
    yinit = Vector{Float32}(undef, size)
    for i in 0:size-1
        x[i+1] = Float32(i) + 0.1f0
        y[i+1] = Float32(i) + 1.0f0
        yinit[i+1] = y[i+1]
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            for d in 0:ndevices-1
                @pragma "omp target enter data map(alloc: x[d*BS+1:(d+1)*BS]) device(d)"
                @pragma "omp target enter data map(alloc: y[d*BS+1:(d+1)*BS]) device(d)"
            end

            for d in 0:ndevices-1
                j = d * BS

                @pragma "omp target update to(x[j+1:j+BS]) device(d) depend(out: x[j+1:j+BS]) nowait"
                @pragma "omp target update to(y[j+1:j+BS]) device(d) depend(out: y[j+1:j+BS]) nowait"

                @pragma "omp target teams distribute parallel for device(d) nowait depend(in: x[j+1:j+BS]) depend(out: y[j+1:j+BS]) firstprivate(alpha, j)" for i in 0:BS-1
                    y[i+j+1] = alpha * x[i+j+1] + y[i+j+1]
                end

                @pragma "omp target update from(y[j+1:j+BS]) device(d) depend(in: y[j+1:j+BS]) nowait"
            end

            @pragma "omp taskwait"

            for d in 0:ndevices-1
                @pragma "omp target exit data map(release: x[d*BS+1:(d+1)*BS]) device(d)"
                @pragma "omp target exit data map(release: y[d*BS+1:(d+1)*BS]) device(d)"
            end
        end
    end

    for i in 0:size-1
        @CHECK_NEAR(y[i+1], yinit[i+1] + alpha * x[i+1], 1e-3)
    end

    TEST_PASS()
end

main()
