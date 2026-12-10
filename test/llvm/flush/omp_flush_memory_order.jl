# Translated to Julia from openmp/runtime/test/flush/omp_flush_memory_order.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Message passing between two threads using flush directives with
# memory-order clauses, which clang lowers to __kmpc_flush_explicit. This is
# a smoke test of that entry point: on a strongly ordered host such as x86 it
# passes even if the fences are too weak.
using OMP, Test

function main()
    for n in 0:999
        x = 0
        y = 0
        fails = 0
        @pragma "omp parallel num_threads(2) reduction(+: fails)" begin
            if omp_get_thread_num() == 0
                x = 10
                @pragma "omp flush release"
                @pragma "omp atomic write" y = 1
            else
                tmp = 0
                while tmp == 0
                    @pragma "omp atomic read" tmp = y
                end
                @pragma "omp flush acquire"
                if x != 10
                    fails += 1
                end
            end
        end
        if fails != 0
            return 1
        end
    end
    return 0
end

@test main() == 0
