# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

mutable struct S
    s::Culonglong
    t::Culonglong
end

function rbar(p::S, o::S)
    p.s = 1
    o.t != 5 && abort()
    p.t = 9
end

function rbaz(o::S, i::S)
    (o.t != 5 || i.t != 9) && abort()
    o.s *= i.s
end

@pragma "omp declare reduction((+) : S) combiner(omp_out.s += omp_in.s) \
                                         initializer(omp_priv = S(0, 3))"
@pragma "omp declare reduction((*) : S) combiner(rbaz(omp_out, omp_in)) \
                                         initializer(rbar(omp_priv, omp_orig))"

g::S = S(0, 7)
h::S = S(1, 5)

function foo(a, b)
    x = 0
    @pragma "omp taskloop reduction(+: x) in_reduction(+: b[])" for i in 0:63
        x += a[i+1]
        b[] += a[i+1] * 2
    end
    return x
end

function bar(a, b)
    x::Culonglong = 1
    @pragma "omp taskloop reduction(*: x) in_reduction(*: b[])" for i in 0:63
        @pragma "omp task in_reduction(*: x)" x *= a[i+1]
        @pragma "omp task in_reduction(*: b[])" b[] *= (3 - a[i+1])
    end
    return x
end

function baz(i, a, c)
    @pragma "omp task in_reduction(*: h) in_reduction(+: g)" begin
        g.s += 7 * a[i+1]
        h.s *= (3 - c[i+1])
        ((g.t != 7 && g.t != 3) || (h.t != 5 && h.t != 9)) && abort()
    end
end

function main()
    local j, e
    a = Vector{Int}(undef, 64)
    b = Ref(0)
    c = Vector{Int}(undef, 64)
    d = Ref{Culonglong}(1)
    r = 0
    local t
    m = S(0, 7)
    n = S(1, 5)
    for i in 0:63
        a[i+1] = 2 * i
        c[i+1] = 1 + ((i % 3) != 1)
    end
    @pragma "omp parallel reduction(task, +: b[]) reduction(+: r) \
                          reduction(task, *: d[]) reduction(task, +: g, m) \
                          reduction(task, *: h, n) shared(t)" begin
        @pragma "omp masked" begin
            j = foo(a, b)
            t = omp_get_num_threads()
        end
        r += 1
        @pragma "omp single nowait" e = bar(c, d)
        @pragma "omp masked" begin
            @pragma "omp taskloop in_reduction(+: g, m) in_reduction(*: h, n)" for i in 0:63
                g.s += 3 * a[i+1]
                h.s *= (3 - c[i+1])
                m.s += 4 * a[i+1]
                n.s *= c[i+1]
                if (g.t != 7 && g.t != 3) || (h.t != 5 && h.t != 9) ||
                   (m.t != 7 && m.t != 3) || (n.t != 5 && n.t != 9)
                    abort()
                end
                baz(i, a, c)
            end
        end
    end
    @test n.s == Culonglong(1) << 43 && n.t == 5
    @test j == 63 * 64 && b[] == 63 * 64 * 2
    @test e == Culonglong(1) << 43 && d[] == Culonglong(1) << 21
    @test g.s == 63 * 64 * 10 && g.t == 7
    @test h.s == Culonglong(1) << 42 && h.t == 5
    @test m.s == 63 * 64 * 4 && m.t == 7
    @test r == t
end

main()
@test aborts[] == 0
