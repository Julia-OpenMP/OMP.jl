# Translated to Julia from tests/target.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const N = 1024

const DEVICE_ID = 0

function main()
    x = Vector{Float64}(undef, N)
    for i in 0:N-1
        x[i+1] = i
    end

    @pragma "omp parallel num_threads(2)" begin
        # Init
        @pragma "omp single" begin
            @pragma "omp target enter data map(alloc: x[1:N]) device(DEVICE_ID)"
        end

        # Synchronous version
        @pragma "omp single" begin
            @pragma "omp target update to(x[1:N]) device(DEVICE_ID)"

            @pragma "omp target teams distribute parallel for device(DEVICE_ID)" for i in 0:N-1
                x[i+1] = x[i+1] * 2
            end

            @pragma "omp target update from(x[1:N]) device(DEVICE_ID)"

            # test: ensure the vector is correct on host
            for i in 0:N-1
                x[i+1] == i * 2 || abort()
            end
        end

        # Asynchronous version
        @pragma "omp single" begin
            @pragma "omp target update to(x[1:N]) device(DEVICE_ID) depend(out: x) nowait"

            @pragma "omp target teams distribute parallel for device(DEVICE_ID) depend(out: x) nowait" for i in 0:N-1
                x[i+1] = x[i+1] * 2
            end

            @pragma "omp target update from(x[1:N]) device(DEVICE_ID) nowait depend(in: x)"

            @pragma "omp taskwait"

            # test: ensure the vector is correct on host
            for i in 0:N-1
                x[i+1] == i * 2 * 2 || abort()
            end
        end

        # Deinit
        @pragma "omp single" begin
            @pragma "omp target exit data map(release: x[1:N]) device(DEVICE_ID)"
        end
    end
end

main()
@test aborts[] == 0
