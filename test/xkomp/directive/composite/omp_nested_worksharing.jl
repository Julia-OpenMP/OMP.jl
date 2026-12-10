# Translated to Julia from tests/directive/composite/omp_nested_worksharing.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Outer `parallel for` distributes rows across a real team.  Inside each row a
# nested `parallel` region (serialized to one thread by XKOMP) runs an inner
# worksharing loop over the columns.  Correct results require the outer team,
# the nested region and the inner worksharing loop to all behave properly.
using OMP, Test
include("../../common.h.jl")

const ROWS = 32
const COLS = 64

function test_nested_worksharing()
    row_sum = zeros(Int, ROWS)

    @pragma "omp parallel for num_threads(4) shared(row_sum)" for r in 0:ROWS-1
        s = 0

        # nested region (one-thread team) with an inner worksharing loop
        @pragma "omp parallel num_threads(3) shared(s) firstprivate(r)" begin
            @pragma "omp for" for c in 0:COLS-1
                @pragma "omp atomic" s += r + c
            end
        end

        row_sum[r+1] = s
    end

    for r in 0:ROWS-1
        expected = 0
        for c in 0:COLS-1
            expected += r + c
        end
        @CHECK_EQ(row_sum[r+1], expected)
    end
end

for r in 1:REPETITIONS
    test_nested_worksharing()
end
TEST_PASS()
