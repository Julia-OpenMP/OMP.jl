# Translated to Julia from tests/directive/worksharing/single/omp_single_copyprivate.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../../common.h.jl")

function test_copyprivate()
    @pragma "omp parallel num_threads(4)" begin
        local_ = 0

        @pragma "omp single copyprivate(local_)" begin
            local_ = 99
        end

        # copyprivate must broadcast the single thread's value to all threads
        @CHECK_EQ(local_, 99)
    end
end

test_copyprivate()
TEST_PASS()
