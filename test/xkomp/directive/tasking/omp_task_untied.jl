# Translated to Julia from tests/directive/tasking/omp_task_untied.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# An untied task may resume on a different thread than the one it started on.
# Functionally the results must be identical to tied tasks; this checks the
# untied flag is accepted and the tasks run correctly.
using OMP, Test
include("../../common.h.jl")

function test_untied()
    done = zeros(Int, NUM_TASKS)
    executed = 0

    @pragma "omp parallel num_threads(4) shared(done, executed)" begin
        @pragma "omp single" begin
            for i in 0:NUM_TASKS-1
                @pragma "omp task untied firstprivate(i) shared(done, executed) default(none)" begin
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

for r in 1:REPETITIONS
    test_untied()
end
TEST_PASS()
