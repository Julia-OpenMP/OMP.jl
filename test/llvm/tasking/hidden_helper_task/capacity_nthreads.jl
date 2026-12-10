# Translated to Julia from openmp/runtime/test/tasking/hidden_helper_task/capacity_nthreads.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    N = min(max(max(32, 4 * omp_get_max_threads()), 4 * omp_get_num_procs()), typemax(Cint))

    data = zeros(Int, N)

    @pragma "omp parallel for num_threads(N)" for i in 0:N-1
        data[i+1] = i
    end

    @pragma "omp parallel for num_threads(N + 1)" for i in 0:N-1
        data[i+1] += i
    end

    for i in 0:N-1
        @test data[i+1] == 2 * i
    end
end

main()
