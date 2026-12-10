# Translated to Julia from tests/directive/masked/omp_masked.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# `masked` (OpenMP 5.1) is `master` generalized with a `filter` clause: only the
# thread whose team-local id equals the filter (default 0, the primary thread)
# runs the region. Two sub-tests:
#   1. default filter  -> exactly the primary thread (tid 0) enters.
#   2. filter(k)       -> exactly thread k enters.
using OMP, Test
include("../../common.h.jl")

# (1) Default masked: only the primary thread enters.
function test_masked_default()
    entered = 0
    who = -1

    @pragma "omp parallel num_threads(4) shared(entered, who)" begin
        @pragma "omp masked" begin
            @pragma "omp atomic" entered += 1
            who = omp_get_thread_num()
        end

        @pragma "omp barrier"
    end

    @CHECK_EQ(entered, 1)
    @CHECK_EQ(who, 0)
end

# (2) masked filter(k): only thread k enters.
function test_masked_filter()
    k = 2
    entered = 0
    who = -1

    @pragma "omp parallel num_threads(4) shared(entered, who) firstprivate(k)" begin
        @pragma "omp masked filter(k)" begin
            @pragma "omp atomic" entered += 1
            who = omp_get_thread_num()
        end

        @pragma "omp barrier"
    end

    # exactly one thread (tid k) executed the region
    @CHECK_EQ(entered, 1)
    @CHECK_EQ(who, k)
end

test_masked_default()
test_masked_filter()
TEST_PASS()
