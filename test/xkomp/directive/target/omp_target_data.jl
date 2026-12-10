# Translated to Julia from tests/directive/target/omp_target_data.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Complements the explicit enter/exit-data form in omp_target_map.cc with the
# scoped `target data` region, and checks a mid-region device->host update.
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
            @pragma "omp target data map(tofrom: x[1:N]) device(DEVICE)" begin
                @pragma "omp target teams distribute parallel for device(DEVICE)" for i in 0:N-1
                    x[i+1] = x[i+1] + 5.0
                end

                # pull the device copy back mid-region and check it
                @pragma "omp target update from(x[1:N]) device(DEVICE)"
                for i in 0:N-1
                    @CHECK_NEAR(x[i+1], i + 5.0, 1e-9)
                end
            end
            # leaving the region flushes the tofrom mapping back to the host
        end
    end

    for i in 0:N-1
        @CHECK_NEAR(x[i+1], i + 5.0, 1e-9)
    end

    TEST_PASS()
end

main()
