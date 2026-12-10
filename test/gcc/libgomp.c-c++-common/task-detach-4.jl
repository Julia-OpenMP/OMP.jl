# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test detach clause, where a task fulfills its own completion event.
using OMP, Test

function main()
    x = 0

    detach_event = omp_event_handle_t(0x123456789abcdef0)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task detach(detach_event)" begin
                x += 1
                omp_fulfill_event(detach_event)
            end
        end
    end

    @test x == 1
end

main()
