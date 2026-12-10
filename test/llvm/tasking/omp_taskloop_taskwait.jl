# Translated to Julia from openmp/runtime/test/tasking/omp_taskloop_taskwait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    ITERS = 500
    SIZE = 5
    err = 0
    @pragma "omp parallel num_threads(2) reduction(+: err)" begin
        r = 0
        @pragma "omp taskloop grainsize(SIZE) shared(r) nogroup" for i in 0:ITERS-1
            @pragma "omp atomic" r += 1
        end
        @pragma "omp taskwait"
        if r != ITERS
            err += 1
        end
    end
    if err != 0
        return 1
    else
        return 0
    end
end

@test main() == 0
