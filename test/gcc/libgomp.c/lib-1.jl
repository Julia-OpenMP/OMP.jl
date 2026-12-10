# Translated to Julia from libgomp/testsuite/libgomp.c/lib-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    lck = Ref{omp_lock_t}()
    nlck = Ref{omp_nest_lock_t}()

    d = omp_get_wtime()

    omp_init_lock(lck)
    omp_set_lock(lck)
    @test omp_test_lock(lck) == 0
    omp_unset_lock(lck)
    @test omp_test_lock(lck) != 0
    @test omp_test_lock(lck) == 0
    omp_unset_lock(lck)
    omp_destroy_lock(lck)

    omp_init_nest_lock(nlck)
    @test omp_test_nest_lock(nlck) == 1
    omp_set_nest_lock(nlck)
    @test omp_test_nest_lock(nlck) == 3
    omp_unset_nest_lock(nlck)
    omp_unset_nest_lock(nlck)
    @test omp_test_nest_lock(nlck) == 2
    omp_unset_nest_lock(nlck)
    omp_unset_nest_lock(nlck)
    omp_destroy_nest_lock(nlck)

    omp_set_dynamic(1)
    @test omp_get_dynamic() != 0
    omp_set_dynamic(0)
    @test omp_get_dynamic() == 0

    # omp_set_nested/omp_get_nested (removed in OpenMP 6.0) -> their max-active-levels-var equivalents
    omp_set_max_active_levels(omp_get_supported_active_levels())
    @test omp_get_max_active_levels() > 1
    omp_set_max_active_levels(1)
    @test !(omp_get_max_active_levels() > 1)

    omp_set_num_threads(5)
    @test omp_get_num_threads() == 1
    @test omp_get_max_threads() == 5
    @test omp_get_thread_num() == 0
    omp_set_num_threads(3)
    @test omp_get_num_threads() == 1
    @test omp_get_max_threads() == 3
    @test omp_get_thread_num() == 0
    l = 0
    @pragma "omp parallel reduction(|: l)" begin
        l = omp_get_num_threads() != 3
        l |= omp_get_thread_num() < 0
        l |= omp_get_thread_num() >= 3
        @pragma "omp masked" l |= omp_get_thread_num() != 0
    end
    @test l == 0

    @test omp_get_num_procs() > 0
    @test omp_in_parallel() == 0
    @pragma "omp parallel reduction(|: l)" l = omp_in_parallel() == 0
    @pragma "omp parallel reduction(|: l) if(1)" l = omp_in_parallel() == 0
    @test l == 0

    e = omp_get_wtime()
    @test !(d > e)
    d = omp_get_wtick()
    # Negative precision is definitely wrong,
    # bigger than 1s clock resolution is also strange.
    @test !(d <= 0 || d > 1)
end

main()
