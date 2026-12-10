# Translated to Julia from tests/directive/target/omp_target_map.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# With no accelerator present, device 0 is the (host) initial device and the
# regions run as host fallback; the data checks still hold.
using OMP, Test
include("../../common.h.jl")

const N = 1024
const DEVICE = 0

function main()
    x = Vector{Float64}(undef, N)
    for i in 0:N-1
        x[i+1] = Float64(i)
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            # explicit map lifecycle + update + compute on the device
            @pragma "omp target enter data map(alloc: x[1:N]) device(DEVICE)"

            @pragma "omp target update to(x[1:N]) device(DEVICE)"

            @pragma "omp target teams distribute parallel for device(DEVICE)" for i in 0:N-1
                x[i+1] = x[i+1] * 2.0
            end

            @pragma "omp target update from(x[1:N]) device(DEVICE)"

            for i in 0:N-1
                @CHECK_NEAR(x[i+1], i * 2.0, 1e-9)
            end

            @pragma "omp target exit data map(release: x[1:N]) device(DEVICE)"
        end
    end

    # a second, self-contained map(tofrom: ...) form
    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp target teams distribute parallel for map(tofrom: x[1:N]) device(DEVICE)" for i in 0:N-1
                x[i+1] = x[i+1] + 1.0
            end
        end
    end
    for i in 0:N-1
        @CHECK_NEAR(x[i+1], i * 2.0 + 1.0, 1e-9)
    end

    TEST_PASS()
end

main()
