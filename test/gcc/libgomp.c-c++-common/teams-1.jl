# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/teams-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    @pragma "omp teams num_teams(5)" begin
        omp_get_num_teams() != 5 && abort()
        @pragma "omp distribute dist_schedule(static, 1)" for i in 0:4
            omp_get_team_num() != i && abort()
        end
    end
    @pragma "omp teams num_teams(7: 9)" begin
        (omp_get_num_teams() < 7 || omp_get_num_teams() > 9) && abort()
        @pragma "omp distribute dist_schedule(static, 1)" for i in 0:omp_get_num_teams()-1
            omp_get_team_num() != i && abort()
        end
    end
end

main()
@test aborts[] == 0
