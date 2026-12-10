# Translated to Julia from tests/directive/tasking/omp_task_if.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# A false `if` clause makes the task UNDEFERRED. In XKOMP the task is still
# submitted on the normal scheduling path (any thread of the team may run it),
# but the encountering thread suspends until that task completed before
# proceeding -- conveyed by an `undeferred` bit in kmp_tasking_flags set at
# creation, and honoured after commit in __kmpc_omp_task[_with_deps_v2].
# Three sub-tests:
#   1. basic     : the task has completed by the time control returns (before any taskwait).
#   2. nested    : an if(0) task that itself spawns a (deferred) child.
#   3. depend    : an if(0) task with a depend clause runs after its predecessor.
using OMP, Test
include("../../common.h.jl")

# (1) The if(0) task must have completed by the time the construct returns.
function test_if0_basic()
    cond = false   # runtime-false -> undeferred
    x = 0

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp task if(cond) shared(x) default(none)" x = 7

            # the encountering thread suspended until the undeferred task finished,
            # so x is already written here -- even before any taskwait
            @CHECK_EQ(x, 7)

            @pragma "omp taskwait"
            @CHECK_EQ(x, 7)
        end
    end
end

# (2) An undeferred task that spawns a deferred child. The undeferred task is
# waited by the encountering thread; its descendant is waited by the taskgroup.
function test_if0_nested()
    cond = false
    inner, outer = 0, 0

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp taskgroup" begin
                @pragma "omp task if(cond) shared(inner, outer) default(none)" begin
                    outer = 1   # undeferred task body
                    @pragma "omp task shared(inner) default(none)" inner = 2   # deferred grandchild
                end
            end
            # the undeferred task completed (waited on spawn) AND the taskgroup
            # deep-synced its descendant
            @CHECK_EQ(outer, 1)
            @CHECK_EQ(inner, 2)
        end
    end
end

# (3) if(0) with a depend clause: the undeferred task carries its dependences and
# is committed on the normal path, so it runs after its predecessor; the
# encountering thread then suspends until it completed.
function test_if0_depend()
    cond = false
    x, seen = 0, -1

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            @pragma "omp task depend(out: x) shared(x) default(none)" begin
                for i in 0:99999 end  # take a while
                x = 5
            end

            # undeferred: ordered after the producer via its own depend clause
            @pragma "omp task if(cond) depend(in: x) shared(x, seen) default(none)" seen = x

            @CHECK_EQ(seen, 5)

            @pragma "omp taskwait"
        end
    end
end

for r in 1:REPETITIONS
    test_if0_basic()
    test_if0_nested()
    test_if0_depend()
end
TEST_PASS()
