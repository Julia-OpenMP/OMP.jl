# Translated to Julia from libgomp/testsuite/libgomp.c/shared-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    x = Ref{Cint}()

    p = x

    @pragma "omp parallel" begin
        if p !== x
            abort()
        end
    end

    return 0
end

main()
@test aborts[] == 0
