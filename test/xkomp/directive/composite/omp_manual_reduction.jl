# Translated to Julia from tests/directive/composite/omp_manual_reduction.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# XKOMP does not implement the `reduction` clause (see
# worksharing/for/omp_for_reduction.cc, XFAIL).  This is the standard-compliant
# hand-rolled equivalent: each thread accumulates a private partial over its
# share of a worksharing loop, then combines it atomically.
using OMP, Test
include("../../common.h.jl")

function test_manual_reduction()
    a = zeros(Float64, LOOPCOUNT)
    for i in 0:LOOPCOUNT-1
        a[i+1] = 0.5 * i + 1.0
    end

    total = 0.0

    @pragma "omp parallel num_threads(4) shared(a, total)" begin
        local_ = 0.0   # private partial

        @pragma "omp for nowait" for i in 0:LOOPCOUNT-1
            local_ += a[i+1]
        end

        @pragma "omp atomic" total += local_       # combine partials
    end

    expected = 0.0
    for i in 0:LOOPCOUNT-1
        expected += a[i+1]
    end

    @CHECK_NEAR(total, expected, 1e-9)
end

for r in 1:REPETITIONS
    test_manual_reduction()
end
TEST_PASS()
