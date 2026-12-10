# Translated to Julia from libgomp/testsuite/libgomp.c/udr-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

mutable struct S
    s::Int
end

@pragma "omp declare reduction((+) : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : S) combiner(omp_out.s += omp_in.s)"
@pragma "omp declare reduction(foo : Int) combiner(omp_out += omp_in)"

function main()
    u, q = 0, 0
    s, t = S(0), S(0)
    @pragma "omp parallel reduction(+: s, q) reduction(foo: t, u)" begin
        if s.s != 0 || t.s != 0 || u != 0 || q != 0
            abort()
        end
        s.s = 6
        t.s = 8
        u = 9
        q += 1
    end
    @test s.s == 6 * q && t.s == 8 * q && u == 9 * q
end

main()
@test aborts[] == 0
