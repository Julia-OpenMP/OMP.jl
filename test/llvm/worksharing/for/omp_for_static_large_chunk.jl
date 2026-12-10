# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_static_large_chunk.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test makes sure that large chunks sizes are handled correctly
# including internal runtime calculations which incorporate the chunk size
using OMP, Test
include("../../omp_testsuite.h.jl")

const EXIT_SUCCESS = 0
const EXIT_FAILURE = 1

function main(argv)
    num_iters = 0
    counted_iters = 0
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
    # Thread private record of iterations each thread performed
    iters = Vector{Int}(undef, nthreads * num_iters)
    # This will be the list of all iteration performed by every thread
    final_iters = Vector{Int}(undef, nthreads * num_iters)
    for i in 0:nthreads*num_iters-1
        iters[i+1] = -1
        final_iters[i+1] = -1
    end

    @pragma "omp parallel num_threads(nthreads)" begin
        local j = 0
        my_iters = @view iters[omp_get_thread_num()*num_iters+1:end]
        @pragma "omp for schedule(static, chunk)" for i in lb:stride:ub-1
            @pragma "omp atomic" counted_iters += 1
            my_iters[j+1] = i
            j += 1
        end
    end

    # Put all iterations into final_iters then sort it from lowest to highest
    j = 0
    for i in 0:nthreads*num_iters-1
        if iters[i+1] != -1
            final_iters[j+1] = iters[i+1]
            j += 1
        end
    end
    if j != counted_iters
        return EXIT_FAILURE
    end
    sort!(view(final_iters, 1:j))

    # Check for the right number of iterations
    if counted_iters != num_iters
        return EXIT_FAILURE
    end

    # Check that the iterations performed were correct
    j = 0
    for i in lb:stride:ub-1
        if final_iters[j+1] != i
            return EXIT_FAILURE
        end
        j += 1
    end

    return EXIT_SUCCESS
end

omp_set_num_threads(4)  # OMP_NUM_THREADS=4
@test main(["5", "5005", "500", "1000000000"]) == EXIT_SUCCESS
