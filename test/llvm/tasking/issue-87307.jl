# Translated to Julia from openmp/runtime/test/tasking/issue-87307.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

a::Int = 0

function inc_a()
    global a
    @pragma "omp task" begin
        @pragma "omp atomic" a += 1
    end
end

function main()
    global a
    nth_outer = 0
    omp_set_max_active_levels(2)
    omp_set_dynamic(0)

    for n in 0:199
        a = 0
        @pragma "omp parallel num_threads(8)" begin
            if omp_get_thread_num() == 0
                nth_outer = omp_get_num_threads()
            end
            @pragma "omp parallel num_threads(2)" begin
                @pragma "omp masked" for i in 0:49
                    inc_a()
                end
            end
        end
        if a != nth_outer * 50
            return 1
        end
    end

    return 0
end

@test main() == 0
