# Translated to Julia from libgomp/testsuite/libgomp.c/primary-thread-tasking.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# Test to check our primary thread can execute some tasks while waiting for
# other threads.  This to check an edge-case in a recent implementation of the
# barrier tasking mechanism.
# I don't believe there's any way to guarantee that a task will be run on a
# given thread.  Hence I don't know anywhere I can put an `abort` and say we
# failed.  However I can set things up so that we'll timeout if the primary
# thread is not executing any tasks.  That timeout will at least count as a
# fail.
#
# Idea here being that we keep spawning tasks until one is handled by the
# primary thread.  Meanwhile we give the secondary threads lots of
# opportunities to sleep and let the primary thread take a task.
using OMP, Test

const wake_flag = Threads.Atomic{Cint}(0)

const SYS_futex = Sys.ARCH === :x86_64 ? 202 : 98
const FUTEX_WAIT = Cint(0)
const FUTEX_WAKE = Cint(1)
const FUTEX_PRIVATE_FLAG = Cint(128)

function futex(op, val)
    @ccall gc_safe=true syscall(SYS_futex::Clong; pointer_from_objref(wake_flag)::Ptr{Cvoid}, op::Cint, val::Cint,
                                C_NULL::Ptr{Cvoid})::Clong
end

function continue_until_on_thread0()
    if omp_get_thread_num() == 0
        Threads.atomic_add!(wake_flag, Cint(1))
        futex(FUTEX_WAKE | FUTEX_PRIVATE_FLAG, typemax(Cint))
    else
        # If the flag has been set try again.  Otherwise put another few tasks
        # on the task queue.
        if wake_flag[] != 0
            return
        end
        @pragma "omp task" continue_until_on_thread0()
        @pragma "omp task" continue_until_on_thread0()
        @pragma "omp task" continue_until_on_thread0()
        futex(FUTEX_WAIT | FUTEX_PRIVATE_FLAG, Cint(0))
    end
end

function foo()
    @pragma "omp parallel" begin
        if omp_get_thread_num() != 0
            @pragma "omp task" continue_until_on_thread0()
            @pragma "omp task" continue_until_on_thread0()
            # Wait on the master thread to have executed one of the tasks.
            val = wake_flag[]
            while val == 0
                futex(FUTEX_WAIT | FUTEX_PRIVATE_FLAG, val)
                val = wake_flag[]
            end
        end
    end
end

function main()
    foo()
    return 0
end

main()
