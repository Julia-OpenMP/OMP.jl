# Translated to Julia from libgomp/testsuite/libgomp.c/task-reduction-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function bar(a, b, c, d, e, n, f, g)
    @pragma "omp task in_reduction(.*: a[1:n], b[4:3+n], c[n+1:2n], d[1, 1:n], e[1, 2:n+1], f[1, :], g[1, 2:n+1])" begin
        a[1] *= 12
        a[2] *= 13
        b[4] *= 14
        b[5] *= 15
        c[n+1] *= 16
        c[n+2] *= 17
        d[1, 1] *= 18
        d[1, 2] *= 19
        e[1, 2] *= 20
        e[1, 3] *= 21
        f[1, 1] *= 22
        f[1, 2] *= 23
        g[1, 2] *= 24
        g[1, 3] *= 25
    end
end

function baz(n, x, y, f, g)
    a, b, c = Vector{Int}(undef, n), Vector{Int}(undef, n + 3), Vector{Int}(undef, 2 * n)
    d = x
    e = y
    for i in 0:n-1
        a[i+1] = 1
        b[i+4] = 1
        c[i+n+1] = 1
        d[1, i+1] = 1
        e[1, i+2] = 1
        f[1, i+1] = 1
        g[1, i+2] = 1
    end
    @pragma "omp parallel num_threads(2) firstprivate(n) reduction(task, .*: a, b[4:3+n], c[n+1:2n], d[1, 1:n], e[1, 2:n+1], f[1, :], g[1, 2:n+1])" begin
        @pragma "omp masked" bar(a, b, c, d, e, n, f, g)
        @pragma "omp masked" begin
            @pragma "omp task in_reduction(.*: a, b[4:3+n], c[n+1:2n], d[1, 1:n], e[1, 2:n+1], f[1, :], g[1, 2:n+1])" begin
                a[1] *= 2
                a[2] *= 3
                b[4] *= 4
                b[5] *= 5
                c[n+1] *= 6
                c[n+2] *= 7
                d[1, 1] *= 8
                d[1, 2] *= 9
                e[1, 2] *= 10
                e[1, 3] *= 11
                f[1, 1] *= 12
                f[1, 2] *= 13
                g[1, 2] *= 14
                g[1, 3] *= 15
            end
        end
        n = 0
    end
    @test a[1] == 24 && a[2] == 39 && b[4] == 56 && b[5] == 75
    @test c[3] == 96 && c[4] == 119 && d[1, 1] == 144 && d[1, 2] == 171
    @test e[1, 2] == 200 && e[1, 3] == 231 && f[1, 1] == 264 && f[1, 2] == 299
    @test g[1, 2] == 336 && g[1, 3] == 375
end

function main()
    d, e, f, g = Matrix{Int}(undef, 1, 2), Matrix{Int}(undef, 1, 4), Matrix{Int}(undef, 1, 2), Matrix{Int}(undef, 1, 4)
    two = 2
    baz(two, d, e, f, g)
end

main()
