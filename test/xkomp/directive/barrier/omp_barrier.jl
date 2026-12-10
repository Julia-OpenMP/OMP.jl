# Translated to Julia from tests/directive/barrier/omp_barrier.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# After a barrier every thread must observe the writes performed by all other threads
# before the barrier. Thread 0 deliberately writes late (after a short sleep) so a
# broken/no-op barrier would let the other threads read the stale value.
using OMP, Test
include("../../common.h.jl")

function test_barrier()
    result = 0
    flags = zeros(Int, XKOMP_TEST_MAXT)

    @pragma "omp parallel num_threads(4) shared(result, flags)" begin
        tid = omp_get_thread_num()
        nth = omp_get_num_threads()

        if tid == 0
            Libc.systemsleep(0.020)  # 20 ms: make thread 0 the slow producer
            result = 100
        end
        flags[tid+1] = tid + 1

        @pragma "omp barrier"

        # every thread must now see thread 0's late write and all flags
        @CHECK_EQ(result, 100)
        for i in 0:nth-1
            @CHECK_EQ(flags[i+1], i + 1)
        end
    end
end

for r in 1:REPETITIONS
    test_barrier()
end
TEST_PASS()
