# Translated to Julia from openmp/runtime/test/tasking/issue-69368.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    a = Vector{Int}(undef, 2)
    attempt = Threads.Atomic{Int}(0)

    for i in 0:9
        a[1] = a[2] = 0
        @pragma "omp parallel for" for i in 0:1
            a[i+1] = 2
        end
        if a[1] != 2 || a[2] != 2
            return 1
        end

        @pragma "omp teams distribute parallel for if(attempt[] >= 2)" for i in 0:1
            a[i+1] = 1
        end
        if a[1] != 1 || a[2] != 1
            return 1
        end
    end

    return 0
end

# RUN lines: with and without env OMP_NUM_THREADS=1
nthreads = omp_get_max_threads()
for num_threads in (nthreads, 1)
    omp_set_num_threads(num_threads)
    @test main() == 0
end
omp_set_num_threads(nthreads)
