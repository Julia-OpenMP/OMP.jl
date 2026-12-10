# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/default-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    v = 42
    @pragma "omp parallel num_threads(4) default(firstprivate)" begin
        if v != 42
            abort()
        end
        v = omp_get_thread_num()
        @pragma "omp barrier"
        if v != omp_get_thread_num()
            abort()
        end
    end
    @pragma "omp parallel num_threads(4) default(private)" begin
        v = omp_get_thread_num() + 13
        @pragma "omp barrier"
        if v != omp_get_thread_num() + 13
            abort()
        end
    end
end

main()
@test aborts[] == 0
