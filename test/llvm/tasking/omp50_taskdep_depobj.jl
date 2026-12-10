# Translated to Julia from openmp/runtime/test/tasking/omp50_taskdep_depobj.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

# exit(EXIT_FAILURE) in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
exit_failure() = (Threads.atomic_add!(failures, 1); nothing)

a::Int = 0
b::Int = 0

function mutexinoutset_task()
    global b
    if b != 0
        return exit_failure()
    end
    b += 1
    if b != 1
        return exit_failure()
    end
    my_sleep(0.1)
    b -= 1
    if b != 0
        return exit_failure()
    end
end

function main()
    global a, b
    dep_a_in = Ref{omp_depend_t}()
    dep_a_out = Ref{omp_depend_t}()
    dep_a_inout = Ref{omp_depend_t}()
    dep_a_mutexinoutset = Ref{omp_depend_t}()

    a = 0
    b = 0

    @pragma "omp depobj init(in(a): dep_a_in)"
    @pragma "omp depobj init(out(a): dep_a_out)"
    @pragma "omp depobj init(inout(a): dep_a_inout)"
    @pragma "omp depobj init(mutexinoutset(a): dep_a_mutexinoutset)"

    @pragma "omp parallel" begin
        @pragma "omp single" begin

            @pragma "omp task depend(depobj: dep_a_out)" begin
                my_sleep(0.1)
                a = 10
            end

            @pragma "omp task depend(depobj: dep_a_inout)" begin
                my_sleep(0.1)
                a += 1
            end

            @pragma "omp task depend(depobj: dep_a_mutexinoutset)" mutexinoutset_task()
            @pragma "omp task depend(depobj: dep_a_mutexinoutset)" mutexinoutset_task()
            @pragma "omp task depend(depobj: dep_a_mutexinoutset)" mutexinoutset_task()
            @pragma "omp task depend(depobj: dep_a_mutexinoutset)" mutexinoutset_task()
            @pragma "omp task depend(depobj: dep_a_mutexinoutset)" mutexinoutset_task()

            @pragma "omp task depend(depobj: dep_a_in)" begin
                a += 10
            end
        end
    end

    if a != 21
        return 1
    end

    @pragma "omp depobj destroy(dep_a_in)"
    @pragma "omp depobj destroy(dep_a_out)"
    @pragma "omp depobj destroy(dep_a_inout)"
    @pragma "omp depobj destroy(dep_a_mutexinoutset)"

    return 0
end

@test main() == 0
@test failures[] == 0
