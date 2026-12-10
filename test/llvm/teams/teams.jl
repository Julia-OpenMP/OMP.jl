# Translated to Julia from openmp/runtime/test/teams/teams.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# exit(1) in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
fail() = (Threads.atomic_add!(failures, 1); nothing)

const NUM_TEAMS = 2
const NUM_THREADS_PER_TEAM = 3

function main()
    @pragma "omp teams num_teams(NUM_TEAMS)" begin
        members = Vector{Int}(undef, NUM_THREADS_PER_TEAM)
        # Only an upper bound is guaranteed for number of teams
        nteams = omp_get_num_teams()
        if nteams > NUM_TEAMS
            fail()
        end
        for i in 0:NUM_THREADS_PER_TEAM-1
            members[i+1] = -1
        end
        @pragma "omp parallel num_threads(NUM_THREADS_PER_TEAM) private(i)" begin
            tid = omp_get_thread_num()
            team_id = omp_get_team_num()
            nthreads = omp_get_num_threads()
            if nthreads != NUM_THREADS_PER_TEAM
                fail()
            end
            if tid < 0 || tid >= nthreads
                fail()
            end
            if team_id < 0 || team_id > omp_get_num_teams()
                fail()
            end
            members[omp_get_thread_num()+1] = 1
            @pragma "omp barrier"
            @pragma "omp single" begin
                for i in 0:NUM_THREADS_PER_TEAM-1
                    if members[i+1] != 1
                        fail()
                    end
                end
            end
        end
    end
    return 0
end

main()
@test failures[] == 0
