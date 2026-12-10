# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test the task detach clause used together with dependencies.
using OMP, Test

function main()
    local detach_event::omp_event_handle_t
    x, y, z = 0, 0, 0
    local dep

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task depend(out: dep) detach(detach_event)" x += 1

            @pragma "omp task" begin
                y += 1
                omp_fulfill_event(detach_event)
            end

            @pragma "omp task depend(in: dep)" z += 1
        end
    end

    @test x == 1
    @test y == 1
    @test z == 1
end

main()
