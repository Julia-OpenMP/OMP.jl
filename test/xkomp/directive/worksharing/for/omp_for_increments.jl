# Translated to Julia from tests/directive/worksharing/for/omp_for_increments.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Exercises both increment branches of team_t::parallel_for_thread_bounds
# (incr > 0 and incr < 0), which the unit-stride omp_for.cc does not.
using OMP, Test
include("../../../common.h.jl")

function test_positive_stride()
    seen = zeros(Int, LOOPCOUNT)
    count = 0

    @pragma "omp parallel num_threads(4) shared(seen, count)" begin
        @pragma "omp for" for i in 0:3:LOOPCOUNT-1
            @pragma "omp atomic" seen[i+1] += 1
            @pragma "omp atomic" count += 1
        end
    end

    expected = 0
    for i in 0:3:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
        expected += 1
    end
    @CHECK_EQ(count, expected)
end

function test_negative_stride()
    seen = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel num_threads(4) shared(seen)" begin
        @pragma "omp for" for i in LOOPCOUNT-1:-1:0
            @pragma "omp atomic" seen[i+1] += 1
        end
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

for r in 1:REPETITIONS
    test_positive_stride()
    test_negative_stride()
end
TEST_PASS()
