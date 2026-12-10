# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-13.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test that omp_fulfill_event works when called from an external
# non-OpenMP thread.
using OMP, Test

const finished = Threads.Atomic{Cint}(0)
const event_pending = Threads.Atomic{Cint}(0)
detach_event::omp_event_handle_t = 0

function fulfill_thread()
    while finished[] == 0
        if event_pending[] != 0
            omp_fulfill_event(detach_event)
            event_pending[] = 0
        end

        Libc.systemsleep(1)
    end

    return 0
end

function main()
    local dep
    thr = Threads.@spawn fulfill_thread()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            local ev::omp_event_handle_t

            @pragma "omp task depend(out: dep) detach(ev)" begin
                global detach_event = ev
                event_pending[] = 1
            end

            @pragma "omp task depend(in: dep)" begin
                finished[] = 1
            end
        end
    end

    wait(thr)
end

main()
