# Translated to Julia from tests/directive/worksharing/for/omp_for.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# A worksharing loop distributes its iteration space so that every iteration is
# executed exactly once across the team.
using OMP, Test
include("../../../common.h.jl")

function test_for()
    seen = zeros(Int, LOOPCOUNT)

    total = 0

    @pragma "omp parallel num_threads(4) shared(seen, total)" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            # distinct i per thread, but use atomics so an erroneous overlap
            # cannot be masked by a lost update
            @pragma "omp atomic" seen[i+1] += 1

            @pragma "omp atomic" total += 1
        end
    end

    @CHECK_EQ(total, LOOPCOUNT)
    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

for r in 1:REPETITIONS
    test_for()
end
TEST_PASS()
