# Translated to Julia from libgomp/testsuite/libgomp.c/pr42942.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/42942
using OMP, Test

function main()
    e = 0
    omp_set_dynamic(0)
    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1), removed in OpenMP 6.1
    omp_set_max_active_levels(1)
    @test omp_get_max_active_levels() == 1
    @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() == 0 ||
                                                             omp_get_num_threads() != 2
        e = 1
    else
        @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() == 0 ||
                                                                 omp_get_num_threads() != 1
            e = 1
        end
    end
    @test e == 0
    omp_set_max_active_levels(0)
    @test omp_get_max_active_levels() == 0
    @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() != 0 ||
                                                             omp_get_num_threads() != 1
        e = 1
    else
        @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() != 0 ||
                                                                 omp_get_num_threads() != 1
            e = 1
        end
    end
    @test e == 0
    omp_set_max_active_levels(2)
    @test omp_get_max_active_levels() == 2
    @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() == 0 ||
                                                             omp_get_num_threads() != 2
        e = 1
    else
        @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() == 0 ||
                                                                 omp_get_num_threads() != 2
            e = 1
        else
            @pragma "omp parallel num_threads(2) reduction(|: e)" if omp_in_parallel() == 0 ||
                                                                     omp_get_num_threads() != 1
                e = 1
            end
        end
    end
    @test e == 0
    return 0
end

main()
