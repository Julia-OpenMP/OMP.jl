# Translated to Julia from openmp/runtime/test/tasking/omp_untied_taskloop.f90 of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# An untied taskloop leaves its pattern task untied. The runtime starts that
# pattern task and finishes it immediately without executing the loop body, so
# it briefly becomes the thread's current task and needs td_last_tied
# initialized like any other untied task.
#
# This is written in Fortran on purpose: flang honours the untied clause on
# taskloop, whereas clang currently drops it and emits a tied pattern task, so
# the path is not reachable from C.
#
# It does not fault on its own -- the task scheduling constraint only reads
# td_last_tied when a thread's deque is full -- so this is coverage rather than
# a reproducer: in an assertions-enabled build it exercises the
# KMP_DEBUG_ASSERT() in __kmp_task_start() that guards the initialization.
using OMP, Test

function untied_taskloop()
    n = 2048
    reps = 10
    a = zeros(Int, n)

    for r in 1:reps
        @pragma "omp parallel" begin
            @pragma "omp single" begin
                @pragma "omp taskloop untied grainsize(7)" for i in 1:n
                    a[i] = a[i] + 1
                end

                @pragma "omp taskloop untied num_tasks(13)" for i in 1:n
                    a[i] = a[i] + 1
                end
            end
        end
    end

    return !any(a .!= 2 * reps)
end

@test untied_taskloop()
