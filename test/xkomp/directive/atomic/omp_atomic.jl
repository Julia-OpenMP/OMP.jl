# Translated to Julia from tests/directive/atomic/omp_atomic.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Exercises atomic update, capture, read and write under contention.
using OMP, Test
include("../../common.h.jl")

function test_atomic()
    counter = 0     # atomic update target
    nth = 0

    # 1) atomic update under contention
    @pragma "omp parallel num_threads(8) shared(counter, nth)" begin
        if omp_get_thread_num() == 0
            nth = omp_get_num_threads()
        end

        for k in 0:LOOPCOUNT-1
            @pragma "omp atomic update" counter += 1
        end
    end
    @CHECK_EQ(counter, nth * LOOPCOUNT)

    # 2) atomic capture: hand out unique tickets, then assert no duplicates
    next = 0
    ticket_seen = zeros(Int, XKOMP_TEST_MAXT)
    @CHECK(nth <= XKOMP_TEST_MAXT)

    @pragma "omp parallel num_threads(nth) shared(next, ticket_seen)" begin
        @pragma "omp atomic capture" begin my = next; next += 1 end

        @CHECK(my >= 0)
        @CHECK(my < nth)
        # each ticket value handed out exactly once
        @pragma "omp atomic" ticket_seen[my+1] += 1
    end
    @CHECK_EQ(next, nth)
    for i in 0:nth-1
        @CHECK_EQ(ticket_seen[i+1], 1)
    end

    # 3) atomic read / write of a shared flag
    flag = 0
    @pragma "omp parallel num_threads(nth) shared(flag)" begin
        if omp_get_thread_num() == 0
            @pragma "omp atomic write" flag = 7
        end
        @pragma "omp barrier"
        @pragma "omp atomic read" v = flag
        @CHECK_EQ(v, 7)
    end
end

for r in 1:REPETITIONS
    test_atomic()
end
TEST_PASS()
