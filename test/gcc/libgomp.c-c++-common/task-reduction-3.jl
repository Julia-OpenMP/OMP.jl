# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const a = zeros(Int, 2)
const b = Clonglong[9, 11, 1, 1, 1, 13, 15]
const e = [5, 0, 5]
const f = [6, 7, 0, 0, 9]
const g = [1, 0, 0, 2]
const h = [0, 1, 4]
const k = [5 6; 0 0; 0 0; 7 8]
s::Vector{Clonglong} = Clonglong[]
t::Matrix{Clonglong} = zeros(Clonglong, 0, 2)

function foo(n, c, d, m, r, o, p, q)
    for i in 0:1
        @pragma "omp task in_reduction(+: a, c[1:2]) in_reduction(*: b[2 * n + 1:5 * n], d[1:2]) \
                          in_reduction(+: o[n + 1:3 * n], m[2], k[2:3, :], p[1], f[3:4]) \
                          in_reduction(+: q[2:3, :], g[n + 1:3 * n], e[2], h[1], r[3:4]) \
                          in_reduction(*: s[2:3], t[3:4, :])" begin
            a[1] += 7
            a[2] += 17
            b[3] *= 2
            b[5] *= 2
            c[1] += 6
            d[2] *= 2
            e[2] += 19
            f[3] += 21
            f[4] += 23
            g[2] += 25
            g[3] += 27
            h[1] += 29
            k[2, 1] += 31
            k[3, 2] += 33
            m[2] += 19
            r[3] += 21
            r[4] += 23
            o[2] += 25
            o[3] += 27
            p[1] += 29
            q[2, 1] += 31
            q[3, 2] += 33
            s[2] *= 2
            t[3, 1] *= 2
            t[4, 2] *= 2
        end
    end
end

function test(n)
    c = [0, 0]
    p = [0, 1, 4]
    q = [5 6; 0 0; 0 0; 7 8]
    ss = Clonglong[5, 1, 1, 6]
    tt = Clonglong[9 10; 11 12; 1 1; 1 1; 13 14]
    global s = ss
    global t = tt
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            d = Clonglong[1, 1]
            m = [5, 0, 5]
            r = [6, 7, 0, 0, 9]
            o = [1, 0, 0, 2]
            @pragma "omp taskgroup task_reduction(+: a, c) task_reduction(*: b[2 * n + 1:5 * n], d) \
                                   task_reduction(+: e[2], f[3:4], g[n + 1:3 * n], h[1], k[2:3, 1:2]) \
                                   task_reduction(+: o[n + 1:3 * n], m[2], q[2:3, :], p[1], r[3:4]) \
                                   task_reduction(*: t[3:4, :], s[2:n + 2])" begin
                for i in 0:3
                    @pragma "omp task in_reduction(+: a, c) in_reduction(*: b[2 * n + 1:5 * n], d) \
                                      in_reduction(+: o[n + 1:3 * n], q[2:3, :], p[1], m[2], r[3:4]) \
                                      in_reduction(+: g[n + 1:3 * n], e[2], k[2:3, :], h[1], f[3:4]) \
                                      in_reduction(*: s[2:3], t[3:4, :])" begin
                        a[1] += 2
                        a[2] += 3
                        b[3] *= 2
                        f[4] += 8
                        g[2] += 9
                        g[3] += 10
                        h[1] += 11
                        k[2, 2] += 13
                        k[3, 2] += 15
                        m[2] += 16
                        r[3] += 8
                        s[2] *= 2
                        t[3, 2] *= 2
                        t[4, 2] *= 2
                        for j in 0:1
                            @pragma "omp task in_reduction(+: a, c[1:2]) \
                                              in_reduction(*: b[2 * n + 1:5 * n], d[n:2 * n]) \
                                              in_reduction(+: e[2], f[3:4], g[n + 1:3 * n], h[1], k[2:3, 1:2]) \
                                              in_reduction(+: m[2], r[3:4], o[n + 1:3 * n], p[1], q[2:3, 1:2]) \
                                              in_reduction(*: s[n + 1:n + 2], t[3:4, :])" begin
                                m[2] += 6
                                r[3] += 7
                                q[2, 1] += 17
                                q[3, 1] += 19
                                a[1] += 4
                                a[2] += 5
                                b[4] *= 2
                                b[5] *= 2
                                f[4] += 18
                                g[2] += 29
                                g[3] += 18
                                h[1] += 19
                                s[3] *= 2
                                t[3, 1] *= 2
                                t[4, 1] *= 2
                                foo(n, c, d, m, r, o, p, q)
                                r[4] += 18
                                o[2] += 29
                                o[3] += 18
                                p[1] += 19
                                c[1] += 4
                                c[2] += 5
                                d[1] *= 2
                                e[2] += 6
                                f[3] += 7
                                k[2, 1] += 17
                                k[3, 1] += 19
                            end
                        end
                        r[4] += 8
                        o[2] += 9
                        o[3] += 10
                        p[1] += 11
                        q[2, 2] += 13
                        q[3, 2] += 15
                        b[4] *= 2
                        c[1] += 4
                        c[2] += 9
                        d[1] *= 2
                        e[2] += 16
                        f[3] += 8
                    end
                end
            end
            if !(d[1] == 1 << (8 + 4) &&
                 d[2] == 1 << 16 &&
                 m[1] == 5 &&
                 m[2] == 19 * 16 + 6 * 8 + 16 * 4 &&
                 m[3] == 5 &&
                 r[1] == 6 &&
                 r[2] == 7 &&
                 r[3] == 21 * 16 + 7 * 8 + 8 * 4 &&
                 r[4] == 23 * 16 + 18 * 8 + 8 * 4 &&
                 r[5] == 9 &&
                 o[1] == 1 &&
                 o[2] == 25 * 16 + 29 * 8 + 9 * 4 &&
                 o[3] == 27 * 16 + 18 * 8 + 10 * 4 &&
                 o[4] == 2)
                abort()
            end
        end
    end
    @test a[1] == 7 * 16 + 4 * 8 + 2 * 4 &&
          a[2] == 17 * 16 + 5 * 8 + 3 * 4 &&
          b[1] == 9 &&
          b[2] == 11 &&
          b[3] == 1 << (16 + 4) &&
          b[4] == 1 << (8 + 4) &&
          b[5] == 1 << (16 + 8) &&
          b[6] == 13 &&
          b[7] == 15 &&
          c[1] == 6 * 16 + 4 * 8 + 4 * 4 &&
          c[2] == 5 * 8 + 9 * 4 &&
          e[1] == 5 &&
          e[2] == 19 * 16 + 6 * 8 + 16 * 4 &&
          e[3] == 5 &&
          f[1] == 6 &&
          f[2] == 7 &&
          f[3] == 21 * 16 + 7 * 8 + 8 * 4 &&
          f[4] == 23 * 16 + 18 * 8 + 8 * 4 &&
          f[5] == 9 &&
          g[1] == 1 &&
          g[2] == 25 * 16 + 29 * 8 + 9 * 4 &&
          g[3] == 27 * 16 + 18 * 8 + 10 * 4 &&
          g[4] == 2 &&
          h[1] == 29 * 16 + 19 * 8 + 11 * 4 &&
          h[2] == 1 &&
          h[3] == 4 &&
          k[1, 1] == 5 &&
          k[1, 2] == 6 &&
          k[2, 1] == 31 * 16 + 17 * 8 &&
          k[2, 2] == 13 * 4 &&
          k[3, 1] == 19 * 8 &&
          k[3, 2] == 33 * 16 + 15 * 4 &&
          k[4, 1] == 7 &&
          k[4, 2] == 8 &&
          p[1] == 29 * 16 + 19 * 8 + 11 * 4 &&
          p[2] == 1 &&
          p[3] == 4 &&
          q[1, 1] == 5 &&
          q[1, 2] == 6 &&
          q[2, 1] == 31 * 16 + 17 * 8 &&
          q[2, 2] == 13 * 4 &&
          q[3, 1] == 19 * 8 &&
          q[3, 2] == 33 * 16 + 15 * 4 &&
          q[4, 1] == 7 &&
          q[4, 2] == 8 &&
          ss[1] == 5 &&
          ss[2] == 1 << (16 + 4) &&
          ss[3] == 1 << 8 &&
          ss[4] == 6 &&
          tt[1, 1] == 9 &&
          tt[1, 2] == 10 &&
          tt[2, 1] == 11 &&
          tt[2, 2] == 12 &&
          tt[3, 1] == 1 << (16 + 8) &&
          tt[3, 2] == 1 << 4 &&
          tt[4, 1] == 1 << 8 &&
          tt[4, 2] == 1 << (16 + 4) &&
          tt[5, 1] == 13 &&
          tt[5, 2] == 14
end

test(1)
@test aborts[] == 0
