# Translated to Julia from openmp/runtime/test/worksharing/for/omp_nonmonotonic_dynamic1.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# The test checks iterations distribution for OMP 5.0 nonmonotonic OMP_SCHEDULE
# case #threads > #chunks (fallback to monotonic dynamic)
using OMP, Test

const ITERS = 100
const CHUNK = 10
err::Int = 0

function main()
    global err
    it = Vector{Int}(undef, ITERS)
    omp_set_num_threads(16)  # #threads is bigger than #chunks
    @pragma "omp parallel for schedule(runtime)" for i in 0:ITERS-1
        it[i+1] = omp_get_thread_num()
    end
    # check that each chunk executed by single thread
    for ch in 0:ITERS÷CHUNK-1
        iter = ch * CHUNK
        nt = it[iter+1]  # thread number
        for i in 1:CHUNK-1
            if nt != it[iter+i+1]
                err += 1
            end
        end
    end
    if err > 0
        return 1
    end
    return 0
end

# OMP_SCHEDULE=nonmonotonic:dynamic,10 (dynamic without monotonic modifier is nonmonotonic)
omp_set_schedule(omp_sched_dynamic, 10)
@test main() == 0
