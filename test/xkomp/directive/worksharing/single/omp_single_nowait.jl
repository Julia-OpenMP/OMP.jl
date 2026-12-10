# Translated to Julia from tests/directive/worksharing/single/omp_single_nowait.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Still exactly one thread executes the region, but threads are not
# synchronized at its end -- so we add an explicit barrier before the
# cross-thread check.
using OMP, Test
include("../../../common.h.jl")

function test_single_nowait()
    entered = 0

    @pragma "omp parallel num_threads(4) shared(entered)" begin
        @pragma "omp single nowait" begin
            @pragma "omp atomic" entered += 1
        end

        # no implicit barrier from `single nowait`; synchronize explicitly
        @pragma "omp barrier"
        @CHECK_EQ(entered, 1)
    end

    @CHECK_EQ(entered, 1)
end

for r in 1:REPETITIONS
    test_single_nowait()
end
TEST_PASS()
