# Translated to Julia from tests/directive/parallel/omp_parallel.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# #pragma omp parallel : every thread of the team runs the region exactly once.
using OMP, Test
include("../../common.h.jl")

function test_omp_parallel()
    seen = zeros(Int, XKOMP_TEST_MAXT)

    team_size = 0

    @pragma "omp parallel num_threads(4) shared(seen, team_size)" begin
        tid = omp_get_thread_num()
        nth = omp_get_num_threads()

        @CHECK(nth >= 1)
        @CHECK(nth <= XKOMP_TEST_MAXT)
        @CHECK(tid >= 0)
        @CHECK(tid < nth)

        seen[tid+1] = 1

        # all threads observe the same team size; the trailing implicit barrier
        # makes this write visible to the post-region read below
        if tid == 0
            team_size = nth
        end
    end

    @CHECK(team_size >= 1)

    count = 0
    for i in 0:XKOMP_TEST_MAXT-1
        count += seen[i+1]
    end

    # exactly the threads [0, team_size) ran, once each
    @CHECK_EQ(count, team_size)
    for i in 0:team_size-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

# outside any parallel region the spec mandates 1
@CHECK_EQ(omp_get_num_threads(), 1)

for r in 1:REPETITIONS
    test_omp_parallel()
end
TEST_PASS()
