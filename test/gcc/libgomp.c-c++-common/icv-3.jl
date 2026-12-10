# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/icv-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    @test haskey(ENV, "OMP_NUM_TEAMS") || omp_get_max_teams() == 0
    omp_set_num_teams(7)
    @test omp_get_max_teams() == 7
    @test haskey(ENV, "OMP_TEAMS_THREAD_LIMIT") || omp_get_teams_thread_limit() == 0
    omp_set_teams_thread_limit(15)
    @test omp_get_teams_thread_limit() == 15
    @pragma "omp teams" begin
        @pragma "omp parallel if(false)" if omp_get_max_teams() != 7 ||
                                             omp_get_teams_thread_limit() != 15 ||
                                             omp_get_num_teams() < 1 ||
                                             omp_get_num_teams() > 7 ||
                                             omp_get_team_num() < 0 ||
                                             omp_get_team_num() >= omp_get_num_teams() ||
                                             omp_get_thread_limit() < 1 ||
                                             omp_get_thread_limit() > 15
            abort()
        end
    end
    @pragma "omp teams num_teams(5) thread_limit(13)" begin
        @pragma "omp parallel if(false)" if omp_get_max_teams() != 7 ||
                                             omp_get_teams_thread_limit() != 15 ||
                                             omp_get_num_teams() != 5 ||
                                             omp_get_team_num() < 0 ||
                                             omp_get_team_num() >= omp_get_num_teams() ||
                                             omp_get_thread_limit() < 1 ||
                                             omp_get_thread_limit() > 13
            abort()
        end
    end
    @pragma "omp teams num_teams(8) thread_limit(16)" begin
        @pragma "omp parallel if(false)" if omp_get_max_teams() != 7 ||
                                             omp_get_teams_thread_limit() != 15 ||
                                             omp_get_num_teams() != 8 ||
                                             omp_get_team_num() < 0 ||
                                             omp_get_team_num() >= omp_get_num_teams() ||
                                             omp_get_thread_limit() < 1 ||
                                             omp_get_thread_limit() > 16
            abort()
        end
    end
end

main()
@test aborts[] == 0
