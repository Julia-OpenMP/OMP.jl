# Translated to Julia from openmp/runtime/test/teams/teams-atomic.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Check that omp atomic is permitted and behaves when strictly nested within
# omp teams.  This is an extension to OpenMP 5.2 and is enabled by default.
using OMP, Test

# High parallelism increases our chances of detecting a lack of atomicity.
const NUM_TEAMS_TRY = 256

function main()
    x = 0
    local numTeams
    @pragma "omp teams num_teams(NUM_TEAMS_TRY)" begin
        @pragma "omp atomic update" x += 1
        if omp_get_team_num() == 0
            numTeams = omp_get_num_teams()
        end
    end
    @test x == numTeams

    xCaptured = Vector{Bool}(undef, numTeams)
    fill!(xCaptured, false)
    x = 0
    @pragma "omp teams num_teams(NUM_TEAMS_TRY)" begin
        local v
        @pragma "omp atomic capture" begin
            v = x
            x += 1
        end
        xCaptured[v+1] = true
    end
    @test x == numTeams
    xCapturedCount = 0
    for i in 0:numTeams-1
        if xCaptured[i+1]
            xCapturedCount += 1
        end
    end
    @test xCapturedCount == numTeams
    return 0
end

main()
