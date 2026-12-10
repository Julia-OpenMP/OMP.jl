# Translated to Julia from tests/directive/target/omp_target_update.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Chains an asynchronous host->device update, an asynchronous device kernel and
# an asynchronous device->host update with dependences, then joins with taskwait.
using OMP, Test
include("../../common.h.jl")

const N = 1024
const DEVICE = 0

function main()
    x = Vector{Int}(undef, N)
    for i in 0:N-1
        x[i+1] = i
    end

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp target enter data map(alloc: x[1:N]) device(DEVICE)"

            # h2d, kernel, d2h all deferred (nowait) and ordered through `x`
            @pragma "omp target update to(x[1:N]) device(DEVICE) depend(out: x) nowait"

            @pragma "omp target teams distribute parallel for device(DEVICE) depend(out: x) nowait" for i in 0:N-1
                x[i+1] = x[i+1] * 3
            end

            @pragma "omp target update from(x[1:N]) device(DEVICE) depend(in: x) nowait"

            @pragma "omp taskwait"   # join the asynchronous chain

            for i in 0:N-1
                @CHECK_EQ(x[i+1], i * 3)
            end

            @pragma "omp target exit data map(release: x[1:N]) device(DEVICE)"
        end
    end

    TEST_PASS()
end

main()
