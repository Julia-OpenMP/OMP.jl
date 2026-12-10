# Translated to Julia from libgomp/testsuite/libgomp.c/thread-limit-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    @pragma "omp teams thread_limit(1)" begin
        @pragma "omp parallel if(0)" begin
            if omp_get_thread_limit() != 1
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
