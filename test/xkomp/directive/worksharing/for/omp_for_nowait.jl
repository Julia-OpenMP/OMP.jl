# Translated to Julia from tests/directive/worksharing/for/omp_for_nowait.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Two consecutive nowait loops over independent data: correctness must hold
# without the barrier between them.
using OMP, Test
include("../../../common.h.jl")

function test_nowait()
    a = zeros(Int, LOOPCOUNT)
    b = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel num_threads(4) shared(a, b)" begin
        @pragma "omp for nowait" for i in 0:LOOPCOUNT-1
            a[i+1] = i + 1
        end

        @pragma "omp for nowait" for i in 0:LOOPCOUNT-1
            b[i+1] = 2 * (i + 1)
        end
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(a[i+1], i + 1)
        @CHECK_EQ(b[i+1], 2 * (i + 1))
    end
end

for r in 1:REPETITIONS
    test_nowait()
end
TEST_PASS()
