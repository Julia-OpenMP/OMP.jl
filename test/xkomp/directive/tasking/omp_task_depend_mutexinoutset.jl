# Translated to Julia from tests/directive/tasking/omp_task_depend_mutexinoutset.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Many tasks update the same scalar through a mutexinoutset dependence.  Mutual
# exclusion means the updates can happen in any order but never concurrently,
# so a plain (non-atomic) read-modify-write must not lose updates.
using OMP, Test
include("../../common.h.jl")

function test_mutexinoutset()
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            x = 0   # dependency token AND the accumulator

            for i in 0:NUM_TASKS-1
                @pragma "omp task depend(mutexinoutset: x) shared(x) default(none)" begin
                    # no atomic on purpose: mutexinoutset must serialize these
                    x = x + 1
                end
            end

            @pragma "omp taskwait"
            @CHECK_EQ(x, NUM_TASKS)
        end
    end
end

for r in 1:REPETITIONS
    test_mutexinoutset()
end
TEST_PASS()
