# Translated to Julia from libgomp/testsuite/libgomp.c/teams-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    omp_set_dynamic(0)
    # omp_set_nested(1), removed in OpenMP 6.0
    omp_set_max_active_levels(omp_get_supported_active_levels())
    @pragma "omp teams thread_limit(2)" begin
        @pragma "omp distribute dist_schedule(static, 1)" for i in 0:0
            if (omp_in_parallel() != 0
                || omp_get_level() != 0
                || omp_get_ancestor_thread_num(0) != 0
                || omp_get_ancestor_thread_num(1) != -1)
                abort()
            end
        end
        @pragma "omp parallel num_threads(2)" begin
            if (omp_in_parallel() == 0
                || omp_get_level() != 1
                || omp_get_ancestor_thread_num(0) != 0
                || omp_get_ancestor_thread_num(1) != omp_get_thread_num()
                || omp_get_ancestor_thread_num(2) != -1)
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
