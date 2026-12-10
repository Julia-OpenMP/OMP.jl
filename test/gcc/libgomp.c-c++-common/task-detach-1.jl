# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test chaining of detached tasks, with each task fulfilling the
# completion event of the previous one.
using OMP, Test

function main()
    local detach_event1::omp_event_handle_t, detach_event2::omp_event_handle_t
    x, y, z = 0, 0, 0

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task detach(detach_event1)" x += 1

            @pragma "omp task detach(detach_event2)" begin
                y += 1
                omp_fulfill_event(detach_event1)
            end

            @pragma "omp task" begin
                z += 1
                omp_fulfill_event(detach_event2)
            end
        end
    end

    @test x == 1
    @test y == 1
    @test z == 1
end

main()
