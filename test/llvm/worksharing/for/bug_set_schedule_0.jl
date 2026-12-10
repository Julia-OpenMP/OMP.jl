# Translated to Julia from openmp/runtime/test/worksharing/for/bug_set_schedule_0.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

# exit() in code run by OpenMP threads, where `@test` cannot record
const exits = Threads.Atomic{Int}(0)
exit(status) = (Threads.atomic_add!(exits, 1); nothing)

# Test that the chunk size is set to default (1) when
# chunk size <= 0 is specified
a::Int = 0

function test_set_schedule_0()
    global a
    a = 0
    omp_set_schedule(omp_sched_dynamic, 0)

    @pragma "omp parallel" begin
        @pragma "omp for schedule(runtime)" for i in 0:9
            @pragma "omp atomic" a += 1
            if a > 10
                exit(1)
            end
        end
    end
    return a == 10
end

for _ in 1:REPETITIONS
    @test test_set_schedule_0()
end
@test exits[] == 0
