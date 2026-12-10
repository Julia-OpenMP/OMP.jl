# Translated to Julia from libgomp/testsuite/libgomp.c/lock-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    l = 0
    lock = Ref{omp_nest_lock_t}()
    omp_init_nest_lock(lock)
    @pragma "omp parallel reduction(+: l) num_threads(1)" begin
        if omp_test_nest_lock(lock) != 1
            l += 1
        end
        if omp_test_nest_lock(lock) != 2
            l += 1
        end
        @pragma "omp task if(0) shared(lock, l)" begin
            if omp_test_nest_lock(lock) != 0
                l += 1
            end
        end
        @pragma "omp taskwait"
        if omp_test_nest_lock(lock) != 3
            l += 1
        end
        omp_unset_nest_lock(lock)
        omp_unset_nest_lock(lock)
        omp_unset_nest_lock(lock)
    end
    @test l == 0
    omp_destroy_nest_lock(lock)
end

main()
