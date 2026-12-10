# Translated to Julia from openmp/runtime/test/tasking/issue-69733.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

a::Int = 0

function inc_a()
    global a
    @pragma "omp atomic" a += 1
end

function root_team_detached()
    global a = 0
    ev = omp_event_handle_t(0)
    @pragma "omp task detach(ev)" inc_a()
    omp_fulfill_event(ev)
    @test a == 1
end

function root_team_hidden_helpers()
    global a = 0
    @pragma "omp target nowait" inc_a()

    @pragma "omp taskwait"

    @test a == 1
end

function parallel_detached(nth1)
    global a = 0
    evs = Vector{omp_event_handle_t}(undef, nth1)
    @pragma "omp parallel num_threads(nth1)" begin
        tid = omp_get_thread_num()
        e = evs[tid+1]
        @pragma "omp task detach(e)" inc_a()
        omp_fulfill_event(e)
    end
    @test a == nth1
end

function parallel_hidden_helpers(nth1)
    global a = 0
    @pragma "omp parallel num_threads(nth1)" begin
        @pragma "omp target nowait" inc_a()
    end
    @test a == nth1
end

function nested_parallel_detached(nth1, nth2)
    global a = 0
    evs = Vector{Vector{omp_event_handle_t}}(undef, nth1)
    @pragma "omp parallel num_threads(nth1)" begin
        tid = omp_get_thread_num()
        evs[tid+1] = Vector{omp_event_handle_t}(undef, nth2)
        @pragma "omp parallel num_threads(nth2) shared(tid)" begin
            tid2 = omp_get_thread_num()
            e = evs[tid+1][tid2+1]
            @pragma "omp task detach(e)" inc_a()
            omp_fulfill_event(e)
        end
    end
    @test a == nth1 * nth2
end

function nested_parallel_hidden_helpers(nth1, nth2)
    global a = 0
    @pragma "omp parallel num_threads(nth1)" begin
        @pragma "omp parallel num_threads(nth2)" begin
            @pragma "omp target nowait" inc_a()
        end
    end
    @test a == nth1 * nth2
end

function main()
    omp_set_max_active_levels(2)
    omp_set_dynamic(0)

    for i in 0:9
        root_team_detached()
    end

    for i in 0:9
        root_team_hidden_helpers()
    end

    for i in 0:9
        for nth1 in 1:4
            parallel_detached(nth1)
        end
    end

    for i in 0:9
        for nth1 in 1:4
            parallel_hidden_helpers(nth1)
        end
    end

    for i in 0:9
        for nth1 in 1:4
            for nth2 in 1:4
                nested_parallel_detached(nth1, nth2)
            end
        end
    end

    for i in 0:9
        for nth1 in 1:4
            for nth2 in 1:4
                nested_parallel_hidden_helpers(nth1, nth2)
            end
        end
    end

    return 0
end

@test main() == 0
