# Translated to Julia from tests/directive/parallel/omp_parallel_firstprivate.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# firstprivate / shared / private data-sharing on a parallel region.
using OMP, Test
include("../../common.h.jl")

function test_firstprivate()
    fp_init = 12345
    fp = fp_init          # firstprivate: each thread gets its own copy = fp_init
    shared_sum = 0        # shared: combined atomically

    saw_init = zeros(Int, XKOMP_TEST_MAXT)

    team_size = 0

    @pragma "omp parallel num_threads(4) firstprivate(fp) shared(shared_sum, saw_init, team_size)" begin
        tid = omp_get_thread_num()

        # every thread must observe the captured initial value
        saw_init[tid+1] = (fp == fp_init)

        # mutate the private copy: must not leak to other threads or outside
        fp += tid + 1

        @pragma "omp atomic" shared_sum += 1

        if tid == 0
            team_size = omp_get_num_threads()
        end
    end

    # the original variable is unchanged after the region (private copies inside)
    @CHECK_EQ(fp, fp_init)
    @CHECK_EQ(shared_sum, team_size)
    for i in 0:team_size-1
        @CHECK_EQ(saw_init[i+1], 1)
    end
end

for r in 1:REPETITIONS
    test_firstprivate()
end
TEST_PASS()
