# Translated to Julia from tests/directive/worksharing/single/omp_single.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Exactly one thread of the team executes the single region; the implicit
# barrier at its end makes the result visible to every thread.
using OMP, Test
include("../../../common.h.jl")

function test_single()
    entered = 0       # how many threads entered the single
    who = -1          # which thread executed it

    @pragma "omp parallel num_threads(4) shared(entered, who)" begin
        @pragma "omp single" begin
            @pragma "omp atomic" entered += 1
            who = omp_get_thread_num()
        end
        # implicit barrier here: every thread now observes the final values
        @CHECK_EQ(entered, 1)
        @CHECK(who >= 0)
        @CHECK(who < omp_get_num_threads())
    end

    @CHECK_EQ(entered, 1)
end

for r in 1:REPETITIONS
    test_single()
end
TEST_PASS()
