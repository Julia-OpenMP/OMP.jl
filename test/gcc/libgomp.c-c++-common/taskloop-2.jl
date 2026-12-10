# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const u = zeros(Int, 1024)
const v = zeros(Int, 1024)
const w = zeros(Int, 1024)
m::Int = 0

function f1(a, b)
    @pragma "omp taskloop simd default(none) shared(u, v, w) nogroup" for d in a:b-1
        u[d+1] = v[d+1] + w[d+1]
    end
end

function f2(a, b, c)
    local d, e
    @pragma "omp taskloop simd default(none) shared(u, v, w) linear(d: 1) linear(c: 5) lastprivate(e)" for outer d in a:b-1
        u[d+1] = v[d+1] + w[d+1]
        c = c + 5
        e = c + 9
    end
    return d + c + e
end

function f3(a, b)
    local d
    @pragma "omp taskloop simd default(none) shared(u, v, w)" for outer d in a:b-1
        # int *p = &d: no pointer to a local in Julia
        u[d+1] = v[d+1] + w[d+1]
    end
    return d
end

function f4(a, b, c, d)
    local e, f, g
    @pragma "omp taskloop simd default(none) shared(u, v, w) collapse(2) lastprivate(g)" for outer e in a:b-1
        for outer f in c:d-1
            # int *p = &e, *q = &f: no pointers to locals in Julia
            r = 32 * e + f
            u[r+1] = v[r+1] + w[r+1]
            g = r
        end
    end
    return e + f + g
end

function f5(a, b, c, d)
    local e, f
    @pragma "omp taskloop simd default(none) shared(u, v, w) collapse(2)" for outer e in a:b-1
        for outer f in c:d-1
            r = 32 * e + f
            u[r+1] = v[r+1] + w[r+1]
        end
    end
    return e + f
end

function main()
    for i in 0:1023
        v[i+1] = i
        w[i+1] = i + 1
    end
    @pragma "omp parallel" begin
        @pragma "omp single" f1(0, 1024)
    end
    for i in 0:1023
        @test u[i+1] == 2 * i + 1
        v[i+1] = 1024 - i
        w[i+1] = 512 - i
    end
    @pragma "omp parallel" begin
        @pragma "omp single" global m = f2(2, 1022, 17)
    end
    for i in 0:1023
        @test (i < 2 || i >= 1022) ? u[i+1] == 2 * i + 1 : u[i+1] == 1536 - 2 * i
        v[i+1] = i
        w[i+1] = i + 1
    end
    # Julia's loop variables end at the last value of their range (C: past the end)
    @test m == 1021 + 2 * (1020 * 5 + 17) + 9
    @pragma "omp parallel" begin
        @pragma "omp single" global m = f3(0, 1024)
    end
    for i in 0:1023
        @test u[i+1] == 2 * i + 1
        v[i+1] = 1024 - i
        w[i+1] = 512 - i
    end
    @test m == 1023
    @pragma "omp parallel" begin
        @pragma "omp single" global m = f4(0, 32, 0, 32)
    end
    for i in 0:1023
        @test u[i+1] == 1536 - 2 * i
        v[i+1] = i
        w[i+1] = i + 1
    end
    @test m == 31 + 31 + 1023
    @pragma "omp parallel" begin
        @pragma "omp single" global m = f5(0, 32, 0, 32)
    end
    for i in 0:1023
        @test u[i+1] == 2 * i + 1
        v[i+1] = 1024 - i
        w[i+1] = 512 - i
    end
    @test m == 31 + 31
end

main()
