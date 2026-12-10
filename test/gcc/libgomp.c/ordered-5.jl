# Translated to Julia from libgomp/testsuite/libgomp.c/ordered-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const a = zeros(Cint, 1024)
b::Int = -1

function main()
    @pragma "omp parallel for simd ordered" for i in 0:1023
        a[i+1] = i
        @pragma "omp ordered threads simd" begin
            if b + 1 != i
                abort()
            end
            global b = i
        end
        a[i+1] += 3
    end
    @test b == 1023
    for i in 0:1023
        @test a[i+1] == i + 3
    end
    return 0
end

main()
@test aborts[] == 0
