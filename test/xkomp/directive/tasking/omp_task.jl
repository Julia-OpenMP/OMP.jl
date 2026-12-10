# Translated to Julia from tests/directive/tasking/omp_task.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# A single thread spawns many tasks; the team executes them; taskwait joins.
# Also checks firstprivate (captured by value) vs shared (written back).
using OMP, Test
include("../../common.h.jl")

function test_many_tasks()
    done = zeros(Int, NUM_TASKS)
    executed = 0

    @pragma "omp parallel num_threads(4) shared(done, executed)" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                @pragma "omp task firstprivate(i) shared(done, executed) default(none)" begin
                    done[i+1] = 1
                    @pragma "omp atomic" executed += 1
                end
            end
            @pragma "omp taskwait"

            for i in 0:NUM_TASKS-1
                @CHECK_EQ(done[i+1], 1)
            end
            @CHECK_EQ(executed, NUM_TASKS)
        end
    end
end

function test_data_sharing()
    x = 42   # firstprivate -> captured by value
    y = 0    # shared       -> written by the task

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp task firstprivate(x) shared(y) default(none)" begin
                @CHECK_EQ(x, 42)
                y = x + 1
            end
            @pragma "omp taskwait"
            @CHECK_EQ(y, 43)
        end
    end
end

for r in 1:REPETITIONS
    test_many_tasks()
    test_data_sharing()
end
TEST_PASS()
