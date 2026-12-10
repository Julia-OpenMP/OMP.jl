# Translated to Julia from tests/directive/master/omp_master.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Only the master thread (tid 0) executes the region.  master has NO implicit
# barrier, so we add an explicit one before cross-thread checks.
using OMP, Test
include("../../common.h.jl")

function test_master()
    entered = 0
    who = -1

    @pragma "omp parallel num_threads(4) shared(entered, who)" begin
        @pragma "omp masked" begin
            @pragma "omp atomic" entered += 1
            who = omp_get_thread_num()
        end

        @pragma "omp barrier"   # master has no implicit barrier

        @CHECK_EQ(entered, 1)
        @CHECK_EQ(who, 0)     # the master is thread 0
    end

    @CHECK_EQ(entered, 1)
end

for r in 1:REPETITIONS
    test_master()
end
TEST_PASS()
