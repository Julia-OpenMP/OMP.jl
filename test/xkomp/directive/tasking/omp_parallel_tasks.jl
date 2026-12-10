# Translated to Julia from tests/directive/tasking/omp_parallel_tasks.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# omp_task.cc creates all tasks from a single producer thread.  Here every
# thread of the team generates its own tasks and joins them with taskwait,
# exercising concurrent task creation from multiple threads.
using OMP, Test
include("../../common.h.jl")

const PER = 16

function test_parallel_tasks()
    done = zeros(Int, XKOMP_TEST_MAXT * PER)
    nth = 0

    @pragma "omp parallel num_threads(4) shared(done, nth)" begin
        tid = omp_get_thread_num()
        if tid == 0
            nth = omp_get_num_threads()
        end
        @CHECK(tid < XKOMP_TEST_MAXT)

        for k in 0:PER-1
            @pragma "omp task firstprivate(tid, k) shared(done) default(none)" done[tid*PER+k+1] = 1
        end
        @pragma "omp taskwait"   # each thread joins its own children
    end

    for t in 0:nth-1
        for k in 0:PER-1
            @CHECK_EQ(done[t*PER+k+1], 1)
        end
    end
end

for r in 1:REPETITIONS
    test_parallel_tasks()
end
TEST_PASS()
