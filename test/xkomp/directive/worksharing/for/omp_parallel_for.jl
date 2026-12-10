# Translated to Julia from tests/directive/worksharing/for/omp_parallel_for.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# The combined construct must both spawn a team and distribute the loop, with
# every iteration executed once.
using OMP, Test
include("../../../common.h.jl")

function test_parallel_for()
    seen = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel for num_threads(4) shared(seen)" for i in 0:LOOPCOUNT-1
        @pragma "omp atomic" seen[i+1] += 1
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

for r in 1:REPETITIONS
    test_parallel_for()
end
TEST_PASS()
