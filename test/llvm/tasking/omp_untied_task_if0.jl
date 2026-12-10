# Translated to Julia from openmp/runtime/test/tasking/omp_untied_task_if0.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# An untied task whose 'if' clause evaluates to false is executed immediately
# via __kmpc_omp_task_begin_if0(), which makes it the thread's current task.
# It must still inherit td_last_tied from the task it suspends, the way the
# deferred path does in __kmp_invoke_task(). Otherwise it becomes the current
# task with a NULL td_last_tied, and applying the task scheduling constraint
# to any task scheduled from it (here, at the nested taskwait) either asserts
# in __kmp_invoke_task() for an untied candidate, or dereferences NULL in
# __kmp_task_is_allowed() for a tied candidate. See issue #172938.
using OMP, Test

const REPS = 50
const CHILDREN = 16

# Not a constant, so the 'if' clause is a runtime condition and the compiler
# emits the __kmpc_omp_task_begin_if0() path for the false case.
cond::Bool = false

function main()
    counter = 0

    for r in 0:REPS-1
        @pragma "omp parallel" begin
            @pragma "omp single" begin
                @pragma "omp task if(cond) untied" begin
                    for i in 0:CHILDREN-1
                        # A tied child exercises __kmp_task_is_allowed(); an untied child
                        # exercises the inheritance in __kmp_invoke_task().
                        if i % 2 != 0
                            @pragma "omp task" begin
                                @pragma "omp atomic" counter += 1
                            end
                        else
                            @pragma "omp task untied" begin
                                @pragma "omp atomic" counter += 1
                            end
                        end
                    end
                    @pragma "omp taskwait"
                end
            end
        end
    end

    if counter != REPS * CHILDREN
        return 1
    end
    return 0
end

@test main() == 0
