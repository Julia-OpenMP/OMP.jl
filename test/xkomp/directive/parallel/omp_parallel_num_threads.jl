# Translated to Julia from tests/directive/parallel/omp_parallel_num_threads.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# num_threads(k) : the team has exactly k threads (for k up to the limit the
# runtime can honour).  Mirrors LLVM's omp_parallel_num_threads.c but checks
# with assert() and counts participants atomically.
using OMP, Test
include("../../common.h.jl")

function test_num_threads(requested)
    counted = 0
    reported_ok = 1

    @pragma "omp parallel num_threads(requested) shared(counted, reported_ok)" begin
        @pragma "omp atomic" counted += 1

        # every thread must see the same team size
        if omp_get_num_threads() != requested
            @pragma "omp atomic write" reported_ok = 0
        end
    end

    @CHECK_EQ(counted, requested)
    @CHECK_EQ(reported_ok, 1)
end

function main()
    # Probe a team size the runtime is comfortable spawning at top level.
    max_threads = 0
    @pragma "omp parallel" begin
        @pragma "omp masked" max_threads = omp_get_num_threads()
    end
    @CHECK(max_threads >= 1)

    # XKOMP caches at most XKOMP_MAX_CACHED_TEAMS (8) distinct team sizes per
    # process and asserts on overflow, so exercise only a handful of distinct
    # sizes (the probe above already used one slot).  Each size is re-tested
    # across repetitions, which hits the cache rather than growing it.
    cap = max_threads < 6 ? max_threads : 6

    for r in 1:REPETITIONS
        for t in 1:cap
            test_num_threads(t)
        end
    end

    TEST_PASS()
end

main()
