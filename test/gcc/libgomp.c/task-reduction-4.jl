# Translated to Julia from libgomp/testsuite/libgomp.c/task-reduction-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/100471
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

c::Int = 0

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            r = 0
            @pragma "omp taskloop reduction(+: r)" for i in 0:c-1
                r += 1
            end
            if r != 0
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
