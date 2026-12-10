# Translated to Julia from openmp/runtime/test/atomic/omp-atomic-compare-signedness.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Check that omp atomic compare handles signedness of integer comparisons
# correctly.
#
# At one time, a bug sometimes reversed the signedness.
using OMP, Test

# High parallelism increases our chances of detecting a lack of atomicity.
const NUM_THREADS_TRY = 256

function main()
    xs::Cint = -1
    local numThreads
    @pragma "omp parallel for num_threads(NUM_THREADS_TRY)" for i in 0:omp_get_num_threads()-1
        @pragma "omp atomic compare" if xs < i
            xs = i
        end
        if i == 0
            numThreads = omp_get_num_threads()
        end
    end
    @test xs == numThreads - 1

    xu::Cuint = typemax(Cuint)
    @pragma "omp parallel for num_threads(NUM_THREADS_TRY)" for i in 0:omp_get_num_threads()-1
        @pragma "omp atomic compare" if xu > i
            xu = i
        end
    end
    @test xu == 0
    return 0
end

main()
