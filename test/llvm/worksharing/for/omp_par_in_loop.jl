# Translated to Julia from openmp/runtime/test/worksharing/for/omp_par_in_loop.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const TYPE = Clong
const MAX_ITER = TYPE(1000000)
const EVERY = TYPE(100000)

function main()
    x = MAX_ITER
    omp_set_max_active_levels(2)
    omp_set_num_threads(2)
    @pragma "omp parallel for schedule(nonmonotonic:dynamic,1)" for i in TYPE(0):x-1
        tid = omp_get_thread_num()
        omp_set_num_threads(1)
        @pragma "omp parallel proc_bind(spread)" begin
            if i % EVERY == TYPE(0)
                println("Outer thread $tid at iter $i")
            end
        end
    end
    return 0
end

@test main() == 0
