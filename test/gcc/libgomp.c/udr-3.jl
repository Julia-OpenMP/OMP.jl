# Translated to Julia from libgomp/testsuite/libgomp.c/udr-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# S is defined before the reduction: Julia has no incomplete types
mutable struct S
    s::Int
end
function foo end
@pragma "omp declare reduction((+) : S) combiner(foo(omp_out, omp_in))"

function foo(x, y)
    x.s += y.s
end

function main()
    i = 0
    s = S(0)
    @pragma "omp parallel reduction(+: s, i)" begin
        if s.s != 0
            abort()
        end
        s.s = 2
        i = 1
    end
    @test s.s == 2 * i
end

main()
@test aborts[] == 0
