# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-12.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

struct S
    a::NTuple{7,Int}
end

function main()
    s = S((1, 2, 3, 4, 5, 6, 7))
    local x::omp_event_handle_t
    @pragma "omp parallel masked" begin
        @pragma "omp task firstprivate(s) detach(x)" begin
            s.a[4] != 4 && abort()
            omp_fulfill_event(x)
        end
    end
end

main()
@test aborts[] == 0
