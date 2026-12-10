# Translated to Julia from libgomp/testsuite/libgomp.c/pr24455.c and pr24455-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

i::Int = 0
@pragma "omp threadprivate(i)"

function main()
    global i = 0

    @pragma "omp parallel default(none) num_threads(10)" begin
        global i += 1
        @pragma "omp barrier"
        if i != 1
            abort()
        end
    end

    return 0
end

main()
@test aborts[] == 0
