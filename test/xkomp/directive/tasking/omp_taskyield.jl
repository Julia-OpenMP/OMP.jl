# Translated to Julia from tests/directive/tasking/omp_taskyield.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

function test_taskyield()
    done = 0

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp task shared(done) default(none)" begin
                @pragma "omp taskyield"
                done = 1
            end
            @pragma "omp taskwait"
            @CHECK_EQ(done, 1)
        end
    end
end

test_taskyield()
TEST_PASS()
