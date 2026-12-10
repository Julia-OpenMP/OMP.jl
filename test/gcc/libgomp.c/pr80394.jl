# Translated to Julia from libgomp/testsuite/libgomp.c/pr80394.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/80394
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    x = 0
    @pragma "omp parallel shared(x)" begin
        @pragma "omp single" begin
            @pragma "omp task depend(inout: x)" begin
                for i in 0:99999
                    Base.donotdelete(i)
                end
                x += 5
            end
            @pragma "omp task if(false) depend(inout: x)" begin
            end
            if x != 5
                abort()
            end
        end
    end
    return 0
end

main()
@test aborts[] == 0
