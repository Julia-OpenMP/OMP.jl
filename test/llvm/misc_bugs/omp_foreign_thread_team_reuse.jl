# Translated to Julia from openmp/runtime/test/misc_bugs/omp_foreign_thread_team_reuse.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

const NUM_THREADS = 10

# After hot teams were enabled by default, the library started using levels
# kept in the team structure.  The levels are broken in case foreign thread
# exits and puts its team into the pool which is then re-used by another foreign
# thread. The broken behavior observed is when printing the levels for each
# new team, one gets 1, 2, 1, 2, 1, 2, etc.  This makes the library believe that
# every other team is nested which is incorrect.  What is wanted is for the
# levels to be 1, 1, 1, etc.

a::Int = 0
level::Int = 0

struct thread_arg_t
    iterations::Int
end

function thread_function(targ::thread_arg_t)
    iterations = targ.iterations
    @pragma "omp parallel private(i)" begin
        # level should always be 1
        @pragma "omp single" global level = omp_get_level()

        @pragma "omp for" for i in 0:iterations-1
            @pragma "omp atomic" global a += 1
        end
    end
    return nothing
end

function test_omp_team_reuse()
    success = 1
    thread = Vector{Task}(undef, NUM_THREADS)
    thread_arg = Vector{thread_arg_t}(undef, NUM_THREADS)
    # launch NUM_THREADS threads, one at a time to perform thread_function()
    for i in 0:NUM_THREADS-1
        thread_arg[i+1] = thread_arg_t(i + 1)
        thread[i+1] = Threads.@spawn thread_function(thread_arg[i+1])
        wait(thread[i+1])
        # level read in thread_function()'s parallel region should be 1
        if level != 1
            success = 0
        end
    end
    # make sure the for loop works
    known_sum = (NUM_THREADS * (NUM_THREADS + 1)) ÷ 2
    if a != known_sum
        success = 0
    end
    return success
end

for _ in 1:REPETITIONS
    global a = 0
    @test test_omp_team_reuse() != 0
end
