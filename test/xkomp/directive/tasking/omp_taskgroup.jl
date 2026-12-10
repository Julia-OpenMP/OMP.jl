# Translated to Julia from tests/directive/tasking/omp_taskgroup.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# `taskgroup` waits at its end for all DESCENDANT tasks (child tasks and their
# descendants), unlike `taskwait` which only waits for direct children.  Two
# sub-tests:
#   1. flat        : the region's child tasks must all have run at end.
#   2. deep-sync   : each child spawns a GRANDCHILD but does NOT taskwait for it;
#                    only the taskgroup's deep sync guarantees the grandchildren
#                    have run once the region ends -- a plain taskwait would not.
using OMP, Test
include("../../common.h.jl")

# The region's child tasks must all have completed at the end of the taskgroup.
function test_taskgroup_flat()
    done = zeros(Int, NUM_TASKS)

    @pragma "omp parallel num_threads(4) shared(done)" begin
        @pragma "omp single" begin
            @pragma "omp taskgroup" begin
                for i in 0:NUM_TASKS-1
                    @pragma "omp task firstprivate(i) shared(done) default(none)" done[i+1] = 1
                end
            end

            for i in 0:NUM_TASKS-1
                @CHECK_EQ(done[i+1], 1)
            end
        end
    end
end

# Deep sync: every child task spawns a grandchild without waiting for it.  Only
# taskgroup's descendant-wide wait guarantees the grandchildren have run by the
# time the region ends (a plain taskwait waits for the children only).
function test_taskgroup_deep()
    grandchild = zeros(Int, NUM_TASKS)

    @pragma "omp parallel num_threads(4) shared(grandchild)" begin
        @pragma "omp single" begin
            @pragma "omp taskgroup" begin
                for i in 0:NUM_TASKS-1
                    # child task: spawns a grandchild, then returns WITHOUT a
                    # taskwait, so the grandchild may still be pending when the
                    # child completes.
                    @pragma "omp task firstprivate(i) shared(grandchild) default(none)" begin
                        @pragma "omp task firstprivate(i) shared(grandchild) default(none)" grandchild[i+1] = 1
                    end
                end
            end

            # taskgroup end deep-synced the whole subtree: grandchildren are done.
            for i in 0:NUM_TASKS-1
                @CHECK_EQ(grandchild[i+1], 1)
            end
        end
    end
end

for r in 1:REPETITIONS
    test_taskgroup_flat()
    test_taskgroup_deep()
end
TEST_PASS()
