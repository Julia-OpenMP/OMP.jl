# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_dynamic_large_chunk.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test makes sure that large chunks sizes are handled correctly
# including internal runtime calculations which incorporate the chunk size
# Only one thread should execute all iterations.
using OMP, Test
include("../../omp_testsuite.h.jl")

const EXIT_SUCCESS = 0
const EXIT_FAILURE = 1

const ull_t = Culonglong

function main(argv)
    local actual_nthreads
    num_iters = ull_t(0)
    counted_iters = ull_t(0)
    if length(argv) != 4
        return EXIT_FAILURE
    end
    lb = parse(Int, argv[1])
    ub = parse(Int, argv[2])
    stride = parse(Int, argv[3])
    chunk = parse(Int, argv[4])
    nthreads = omp_get_max_threads()
    if lb >= ub
        return EXIT_FAILURE
    end
    if stride <= 0
        return EXIT_FAILURE
    end
    if chunk <= 0
        return EXIT_FAILURE
    end
    for i in lb:stride:ub-1
        num_iters += 1
    end

    @pragma "omp parallel num_threads(nthreads)" begin
        @pragma "omp single" actual_nthreads = omp_get_num_threads()

        if actual_nthreads != nthreads
            println("did not create enough threads, skipping test.")
        else
            @pragma "omp for schedule(dynamic, chunk)" for i in lb:stride:ub-1
                counted_iters += 1
            end
        end
    end

    # Check that the number of iterations executed is correct
    if actual_nthreads == nthreads && counted_iters != num_iters
        return EXIT_FAILURE
    end

    return EXIT_SUCCESS
end

# OMP_NUM_THREADS=32 (OMP_WAIT_POLICY=passive has no API)
omp_set_num_threads(32)
@test main(["0", "134217728", "1", "134217728"]) == EXIT_SUCCESS
