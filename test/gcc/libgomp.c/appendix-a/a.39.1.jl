# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.39.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function skip(i)
end

function work(i)
end

function main()
    lck = Ref{omp_lock_t}()
    omp_init_lock(lck)
    @pragma "omp parallel shared(lck) private(id)" begin
        id = omp_get_thread_num()
        omp_set_lock(lck)
        # only one thread at a time can execute this printf
        println("My thread id is $id.")
        omp_unset_lock(lck)
        while omp_test_lock(lck) == 0
            skip(id)  # we do not yet have the lock,
                      # so we must do something else
        end
        work(id)  # we now have the lock
                  # and can do the work
        omp_unset_lock(lck)
    end
    omp_destroy_lock(lck)
    return 0
end

main()
