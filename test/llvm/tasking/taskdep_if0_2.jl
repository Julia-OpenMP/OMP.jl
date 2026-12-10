# Translated to Julia from openmp/runtime/test/tasking/taskdep_if0_2.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

# exit(EXIT_FAILURE) in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
exit_failure() = (Threads.atomic_add!(failures, 1); nothing)

a::Int = 0
b::Int = 0
const task_grabbed = Ref(0)
const task_can_proceed = Ref(0)
const task2_grabbed = Ref(0)
const task2_can_proceed = Ref(0)

function wait_on_flag(flag)
    flag_value = 0
    timelimit = 30
    secs = 0
    while true
        @pragma "omp atomic read" flag_value = flag[]
        my_sleep(1.0)
        secs += 1
        if secs == timelimit
            return exit_failure()
        end
        flag_value == 0 || break
    end
end

function signal_flag(flag)
    @pragma "omp atomic" flag[] += 1
end

function main()
    global a, b

    # Ensure two threads are running
    num_threads = omp_get_max_threads()
    if num_threads < 2
        omp_set_num_threads(2)
    end

    @pragma "omp parallel shared(a)" begin
        a_value = 0
        # Let us be extra safe here
        if omp_get_num_threads() > 1
            @pragma "omp single nowait" begin
                # Schedule independent child task that
                # waits to be flagged after sebsequent taskwait depend()
                @pragma "omp task" begin
                    signal_flag(task_grabbed)
                    wait_on_flag(task_can_proceed)
                end
                # Let another worker thread grab the task to execute
                wait_on_flag(task_grabbed)
                # This should be ignored since the task above has
                # no dependency information
                @pragma "omp task if(false) depend(inout: a)" begin end
                # Signal the independent task to proceed
                signal_flag(task_can_proceed)

                # Schedule child task with dependencies that taskwait does
                # not care about
                @pragma "omp task depend(inout: b)" begin
                    signal_flag(task2_grabbed)
                    wait_on_flag(task2_can_proceed)
                    @pragma "omp atomic" b += 1
                end
                # Let another worker thread grab the task to execute
                wait_on_flag(task2_grabbed)
                # This should be ignored since the task above has
                # dependency information on b instead of a
                @pragma "omp task if(false) depend(inout: a)" begin end
                # Signal the task to proceed
                signal_flag(task2_can_proceed)

                # Generate one child task for taskwait
                @pragma "omp task shared(a) depend(inout: a)" begin
                    my_sleep(1.0)
                    @pragma "omp atomic" a += 1
                end
                @pragma "omp task if(false) depend(inout: a)" begin end

                @pragma "omp atomic read" a_value = a

                if a_value != 1
                    exit_failure()
                end
            end
        end
    end

    return 0
end

@test main() == 0
@test failures[] == 0
