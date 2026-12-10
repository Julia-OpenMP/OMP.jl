# Translated to Julia from libgomp/testsuite/libgomp.c/omp-single-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function single(a, b)
    @pragma "omp single copyprivate(a) copyprivate(b)" begin
        a = b = 5
    end

    if a != b
        abort()
    end
end

function main()
    @pragma "omp parallel" single(1, 2)

    return 0
end

main()
@test aborts[] == 0
