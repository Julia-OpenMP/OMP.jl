# Translated to Julia from libgomp/testsuite/libgomp.c/nested-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    e = zeros(Cint, 3)

    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1), removed in OpenMP 6.1
    omp_set_dynamic(0)
    @test !(omp_in_parallel() != 0 ||
            omp_get_level() != 0 ||
            omp_get_ancestor_thread_num(0) != 0 ||
            omp_get_ancestor_thread_num(-1) != -1 ||
            omp_get_ancestor_thread_num(1) != -1 ||
            omp_get_team_size(0) != 1 ||
            omp_get_team_size(-1) != -1 ||
            omp_get_team_size(1) != -1 ||
            omp_get_active_level() != 0)
    @pragma "omp parallel num_threads(4)" begin
        tn1 = omp_get_thread_num()
        if omp_in_parallel() != 1 ||
           omp_get_num_threads() != 4 ||
           tn1 >= 4 || tn1 < 0 ||
           omp_get_level() != 1 ||
           omp_get_ancestor_thread_num(0) != 0 ||
           omp_get_ancestor_thread_num(1) != tn1 ||
           omp_get_ancestor_thread_num(-1) != -1 ||
           omp_get_ancestor_thread_num(2) != -1 ||
           omp_get_team_size(0) != 1 ||
           omp_get_team_size(1) != omp_get_num_threads() ||
           omp_get_team_size(-1) != -1 ||
           omp_get_team_size(2) != -1 ||
           omp_get_active_level() != 1
            @pragma "omp atomic" e[1] += 1
        end
        @pragma "omp parallel if(false) num_threads(5) firstprivate(tn1)" begin
            tn2 = omp_get_thread_num()
            if omp_in_parallel() != 1 ||
               omp_get_num_threads() != 1 ||
               tn2 != 0 ||
               omp_get_level() != 2 ||
               omp_get_ancestor_thread_num(0) != 0 ||
               omp_get_ancestor_thread_num(1) != tn1 ||
               omp_get_ancestor_thread_num(2) != tn2 ||
               omp_get_ancestor_thread_num(-1) != -1 ||
               omp_get_ancestor_thread_num(3) != -1 ||
               omp_get_team_size(0) != 1 ||
               omp_get_team_size(1) != 4 ||
               omp_get_team_size(2) != 1 ||
               omp_get_team_size(-1) != -1 ||
               omp_get_team_size(3) != -1 ||
               omp_get_active_level() != 1
                @pragma "omp atomic" e[2] += 1
            end
            @pragma "omp parallel num_threads(2) firstprivate(tn1, tn2)" begin
                tn3 = omp_get_thread_num()
                if omp_in_parallel() != 1 ||
                   omp_get_num_threads() != 2 ||
                   tn3 > 1 || tn3 < 0 ||
                   omp_get_level() != 3 ||
                   omp_get_ancestor_thread_num(0) != 0 ||
                   omp_get_ancestor_thread_num(1) != tn1 ||
                   omp_get_ancestor_thread_num(2) != tn2 ||
                   omp_get_ancestor_thread_num(3) != tn3 ||
                   omp_get_ancestor_thread_num(-1) != -1 ||
                   omp_get_ancestor_thread_num(4) != -1 ||
                   omp_get_team_size(0) != 1 ||
                   omp_get_team_size(1) != 4 ||
                   omp_get_team_size(2) != 1 ||
                   omp_get_team_size(3) != 2 ||
                   omp_get_team_size(-1) != -1 ||
                   omp_get_team_size(4) != -1 ||
                   omp_get_active_level() != 2
                    @pragma "omp atomic" e[3] += 1
                end
            end
        end
    end
    @test !(e[1] != 0 || e[2] != 0 || e[3] != 0)
    return 0
end

main()
