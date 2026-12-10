# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/task_dep-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    x = 1
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
        end
    end
end

main()
@test aborts[] == 0
