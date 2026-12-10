# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_collapse_UpperTriangular.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const MAX_BOUND = 64

# To ensure Correctness, only valid iterations are executed and are executed
# only once. Stores the number of times an iteration is executed.
execution_count::Vector{Int} = Int[]
# Stores the number of iterations executed by each thread.
iterations_per_thread::Vector{Int} = Int[]

Alloc(bound1, bound2) = Vector{Int}(undef, bound1 * bound2)

ZeroOut(p, bound1, bound2) = fill!(view(p, 1:bound1*bound2), 0)

Index(p, i, j, bound2) = view(p, i * bound2 + j + 1)

function test(upper_bound)
    total_iterations = upper_bound * (upper_bound + 1) ÷ 2
    num_threads = omp_get_max_threads()
    lower_per_chunk = total_iterations ÷ num_threads
    upper_per_chunk = lower_per_chunk + ((total_iterations % num_threads) != 0 ? 1 : 0)

    omp_set_num_threads(num_threads)

    ZeroOut(execution_count, upper_bound, upper_bound)
    ZeroOut(iterations_per_thread, num_threads, 1)

    @pragma "omp parallel shared(iterations_per_thread, execution_count)" begin
        # Lower triangular execution_count matrix
        @pragma "omp for schedule(static) collapse(2)" for i in 0:upper_bound-1
            for j in i:upper_bound-1
                Index(iterations_per_thread, omp_get_thread_num(), 0, 1)[] += 1
                Index(execution_count, i, j, upper_bound)[] += 1
            end
        end
    end

    # check the execution_count array
    for i in 0:upper_bound-1
        for j in i:upper_bound-1
            value = Index(execution_count, i, j, upper_bound)[]
            # iteration with j<=i are valid, but should have been executed only once
            if value != 1
                return 0
            end
        end
        for j in 0:i-1
            value = Index(execution_count, i, j, upper_bound)[]
            # iteration with j>=i are invalid and should not have been executed
            if value > 0
                return 0
            end
        end
    end

    return 1
end

function main()
    global execution_count = Alloc(MAX_BOUND, MAX_BOUND)
    global iterations_per_thread = Alloc(omp_get_max_threads(), 1)

    for j in 0:MAX_BOUND-1
        if test(j) == 0
            return 1
        end
    end
    return 0
end

@test main() == 0
