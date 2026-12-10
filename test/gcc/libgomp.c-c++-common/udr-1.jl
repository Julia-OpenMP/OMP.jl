# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/udr-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

mutable struct S
    s::Cint
    t::Union{Nothing,S}
end

function foo(out::S, in_::S)
    out.s += in_.s
end

function bar(x::S)
    x.s != 6 && abort()
    x.s = 15
end

function baz(x::S, y::S)
    x.s = 6
    x.t = x
end

# the C struct pointer &omp_priv is the object itself; struct copies are field-wise
@pragma "omp declare reduction(foo : S) combiner(foo(omp_out, omp_in)) \
                                       initializer(omp_priv = let p = S(8, nothing); p.t = p; p end)"
@pragma "omp declare reduction(foo : Cchar, Cint, Cshort) combiner(omp_out += omp_in - 4) \
                                       initializer(omp_priv = 4)"
@pragma "omp declare reduction((+) : S) combiner(foo(omp_out, omp_in)) \
                                       initializer(baz(omp_priv, omp_orig))"

function test(s::S, t::S)
    q = 0
    @pragma "omp parallel num_threads(4) reduction(+: s, q) reduction(foo: t)" begin
        (s.s != 6 || s.t !== s || t.s != 8 || t.t !== t) && abort()
        s.s = 2
        t.s = 3
        q = 1
    end
    @test s.s == 12 + 2 * q && t.s == 14 + 3 * q
end

function main()
    s = S(0, nothing)
    t = S(0, nothing)
    s.s = 9; t.s = 10
    h::Cint = 30
    v::Cint = 2
    q = 0
    @pragma "omp declare reduction(foo : S) combiner(omp_out.s *= omp_in.s) \
                                           initializer(omp_priv = S(omp_orig.s, omp_orig.t))"
    let
        @pragma "omp declare reduction(foo : S) combiner(omp_out.s += omp_in.s) \
                                               initializer(omp_priv = S(omp_orig.s, omp_orig.t))"
        @pragma "omp parallel num_threads(4) reduction(+: t, q) \
                              reduction(min: h) reduction(foo: s, v)" begin
            (s.s != 9 || t.s != 6 || v != 4 || h != typemax(Cint)) && abort()
            # asm volatile optimization barriers on s.s, t.s, h, v: none in Julia
            h = t.s; s.s += 1; t.s += 1; v += 1; q += 1
        end
    end
    @test h == 6 && s.s == 9 + q * 10 && t.s == 10 + q * 7 && v == 2 + q
    s.s = 12
    t.s = 14
    test(s, t)
end

main()
@test aborts[] == 0
