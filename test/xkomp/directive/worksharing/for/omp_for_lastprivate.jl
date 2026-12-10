# Translated to Julia from tests/directive/worksharing/for/omp_for_lastprivate.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# lastprivate must end up holding the value produced by the *logically last*
# iteration; firstprivate must enter each chunk with the captured value.
using OMP, Test
include("../../../common.h.jl")

function test_lastprivate()
    base = 5
    last = -999        # lastprivate target

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp for firstprivate(base) lastprivate(last)" for i in 0:LOOPCOUNT-1
            last = base + i     # last logical iter is i == LOOPCOUNT-1
        end
    end

    @CHECK_EQ(last, base + LOOPCOUNT - 1)
end

for r in 1:REPETITIONS
    test_lastprivate()
end
TEST_PASS()
