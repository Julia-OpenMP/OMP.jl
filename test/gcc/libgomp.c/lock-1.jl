# Translated to Julia from libgomp/testsuite/libgomp.c/lock-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    l = 0
    lock = Ref{omp_nest_lock_t}()
    omp_init_nest_lock(lock)
    @test omp_test_nest_lock(lock) == 1
    @test omp_test_nest_lock(lock) == 2
    @pragma "omp parallel if(0) reduction(+: l)" begin
        # In OpenMP 2.5 this was supposed to return 3,
        # but in OpenMP 3.0 the parallel region has a different
        # task and omp_*_lock_t are owned by tasks, not by threads.
        if omp_test_nest_lock(lock) != 0
            l += 1
        end
    end
    @test l == 0
    @test omp_test_nest_lock(lock) == 3
    omp_unset_nest_lock(lock)
    omp_unset_nest_lock(lock)
    omp_unset_nest_lock(lock)
    omp_destroy_nest_lock(lock)
end

main()
