# Translated to Julia from openmp/runtime/test/worksharing/for/omp_nonmonotonic_nowait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# The test checks nonmonotonic scheduling works correctly when threads
# may execute different loops concurrently.
using OMP, Test

const N = 200
const C = 20
function main()
    l0 = 0
    l1 = 0
    @pragma "omp parallel num_threads(8)" begin
        @pragma "omp for schedule(nonmonotonic:dynamic,C) nowait" for i in 0:N-1
            @pragma "omp atomic" l0 += 1
        end
        @pragma "omp for schedule(nonmonotonic:dynamic,C) nowait" for i in 0:N*N-1
            @pragma "omp atomic" l1 += 1
        end
    end
    if l0 != N || l1 != N * N
        return 1
    else
        return 0
    end
end

@test main() == 0
