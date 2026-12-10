# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-7.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test tasks with detach clause.  Each thread spawns off a chain of tasks,
# that can then be executed by any available thread.  Each thread uses
# taskwait to wait for the child tasks to complete.
using OMP, Test

function main()
    x, y, z = 0, 0, 0
    local thread_count
    local detach_event1::omp_event_handle_t, detach_event2::omp_event_handle_t

    @pragma "omp parallel private(detach_event1, detach_event2)" begin
        @pragma "omp single" thread_count = omp_get_num_threads()

        @pragma "omp task detach(detach_event1) untied" begin
            @pragma "omp atomic update" x += 1
        end

        @pragma "omp task detach(detach_event2) untied" begin
            @pragma "omp atomic update" y += 1
            omp_fulfill_event(detach_event1)
        end

        @pragma "omp task untied" begin
            @pragma "omp atomic update" z += 1
            omp_fulfill_event(detach_event2)
        end

        @pragma "omp taskwait"
    end

    @test x == thread_count
    @test y == thread_count
    @test z == thread_count
end

main()
