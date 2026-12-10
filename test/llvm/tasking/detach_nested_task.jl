# Translated to Julia from openmp/runtime/test/tasking/detach_nested_task.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# The outer detachable task creates multiple child tasks with dependencies
# when the last inner task incremented ret, the task calls omp_fulfill_event
# to release the outer task.
using OMP, Test
include("../omp_testsuite.h.jl")

function foo(n)
    ret = 0
    for i in 0:n-1
        event = omp_event_handle_t(0)
        @pragma "omp task detach(event) firstprivate(i, n) shared(ret)" begin
            for j in 0:n-1
                @pragma "omp task firstprivate(event, i, j, n) shared(ret) default(none) depend(out: ret)" begin
                    my_sleep(0.01)
                    @pragma "omp atomic" ret += 1
                    if j == n - 1
                        omp_fulfill_event(event)
                    end
                end
            end
        end
    end
    # the taskwait only guarantees the outer tasks to complete.
    @pragma "omp taskwait"

    return ret
end

function main()
    ret = 0
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp masked" begin
            ret = foo(8)
        end
    end
    return ret == 64 ? 0 : 1
end

@test main() == 0
