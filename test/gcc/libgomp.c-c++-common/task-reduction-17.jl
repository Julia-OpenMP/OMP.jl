# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-17.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

a::Int = 0

function main()
    @pragma "omp task final(true)" begin
        omp_in_final() == 0 && abort()
        @pragma "omp task" begin
            omp_in_final() == 0 && abort()
            @pragma "omp taskgroup task_reduction(+: a)" begin
                omp_in_final() == 0 && abort()
                @pragma "omp task in_reduction(+: a)" begin
                    global a += 1
                    omp_in_final() == 0 && abort()
                end
            end
            omp_in_final() == 0 && abort()
            @pragma "omp taskwait"
        end
    end
end

main()
@test aborts[] == 0
