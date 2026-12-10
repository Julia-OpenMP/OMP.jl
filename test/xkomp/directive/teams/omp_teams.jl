# Translated to Julia from tests/directive/teams/omp_teams.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

function main()
    nteams = 0

    @pragma "omp teams num_teams(2) shared(nteams)" begin
        @pragma "omp atomic" nteams += 1
    end

    @CHECK(nteams >= 1)

    TEST_PASS()
end

main()
