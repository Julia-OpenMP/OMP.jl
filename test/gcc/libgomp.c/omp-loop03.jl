# Translated to Julia from libgomp/testsuite/libgomp.c/omp-loop03.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

a::Int = 0

function foo()
    global a = 30
    @pragma "omp barrier"
    @pragma "omp for lastprivate(a)" for i in 0:1023
        global a = i
    end
    if a != 1023
        abort()
    end
end

function main()
    @pragma "omp parallel num_threads(64)" foo()

    return 0
end

main()
@test aborts[] == 0
