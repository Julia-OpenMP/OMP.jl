# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

mutable struct S
    s::Clong
    t::Clong
end

function bar(p::S, o::S)
    p.s = 1
    o.t != 5 && abort()
    p.t = 9
end

function baz(o::S, i::S)
    (o.t != 5 || i.t != 9) && abort()
    o.s *= i.s
end

@pragma "omp declare reduction((+) : S) combiner(omp_out.s += omp_in.s) initializer(omp_priv = S(0, 3))"
@pragma "omp declare reduction((*) : S) combiner(baz(omp_out, omp_in)) initializer(bar(omp_priv, omp_orig))"

a::S = S(0, 7)
b::S = S(1, 5)

function foo()
    for i in 0:1
        @pragma "omp task in_reduction(*: b) in_reduction(+: a)" begin
            a.s += 7
            b.s *= 2
            ((a.t != 7 && a.t != 3) || (b.t != 5 && b.t != 9)) && abort()
        end
    end
end

function main()
    c = S(0, 7)
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            d = S(1, 5)
            @pragma "omp taskgroup task_reduction(+: a, c) task_reduction(*: b, d)" begin
                for i in 0:3
                    @pragma "omp task in_reduction(*: b, d) in_reduction(+: a, c)" begin
                        a.s += 7
                        b.s *= 2
                        for j in 0:1
                            @pragma "omp task in_reduction(+: a) in_reduction(*: b) \
                                              in_reduction(+: c) in_reduction(*: d)" begin
                                a.s += 7
                                b.s *= 2
                                c.s += 9
                                d.s *= 3
                                foo()
                                if (a.t != 7 && a.t != 3) || (b.t != 5 && b.t != 9) ||
                                   (c.t != 7 && c.t != 3) || (d.t != 5 && d.t != 9)
                                    abort()
                                end
                            end
                        end
                        c.s += 9
                        d.s *= 3
                        if (a.t != 7 && a.t != 3) || (b.t != 5 && b.t != 9) ||
                           (c.t != 7 && c.t != 3) || (d.t != 5 && d.t != 9)
                            abort()
                        end
                    end
                end
            end
            THREEP4 = 3 * 3 * 3 * 3
            (d.s != THREEP4 * THREEP4 * THREEP4 || d.t != 5) && abort()
        end
    end
    @test a.s == 28 * 7 && a.t == 7 && b.s == 1 << 28 && b.t == 5 &&
          c.s == 12 * 9 && c.t == 7
end

main()
@test aborts[] == 0
