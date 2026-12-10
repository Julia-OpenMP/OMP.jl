# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/loop-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 256
r::Int = 0

function foo(a)
    local i, j
    @pragma "omp loop bind(thread) order(concurrent) private(j) lastprivate(i) reduction(+: r) collapse(1)" for outer i in 0:N-1
        j = i - 2
        a[i+1] = j
        global r += j
    end
end

function bar(a)
    local i, j
    @pragma "omp loop bind(parallel) order(concurrent) private(j) lastprivate(i) reduction(+: r) collapse(1)" for outer i in 0:N-1
        j = i
        a[i+1] = j
        global r += j
    end
end

function baz(a)
    local i, j
    @pragma "omp loop bind(teams) order(concurrent) private(j) lastprivate(i) reduction(+: r)" for outer i in 0:N-1
        j = i + 2
        a[i+1] = j
        global r += j
    end
end

function main()
    local i, j
    a = Vector{Int}(undef, N)
    foo(a)
    for i in 0:N-1
        @test a[i+1] == i - 2
        a[i+1] = -35
    end
    @test r == N * (N - 5) ÷ 2
    global r = 0
    bar(a)
    for i in 0:N-1
        @test a[i+1] == i
        a[i+1] = -35
    end
    @test r == N * (N - 1) ÷ 2
    global r = 0
    @pragma "omp parallel loop private(j) lastprivate(i) reduction(+: r)" for outer i in 0:N-1
        j = i + 4
        a[i+1] = j
        global r += j
    end
    # Julia loop variables end at the last value of their range: N - 1, not N
    @test i == N - 1
    for i in 0:N-1
        @test a[i+1] == i + 4
        a[i+1] = -35
    end
    @test r == N * (N + 7) ÷ 2
    global r = 0
    @pragma "omp parallel" bar(a)
    for i in 0:N-1
        @test a[i+1] == i
        a[i+1] = -35
    end
    @test r == N * (N - 1) ÷ 2
    global r = 0
    @pragma "omp teams" baz(a)
    for i in 0:N-1
        @test a[i+1] == i + 2
        a[i+1] = -35
    end
    @test r == N * (N + 3) ÷ 2
    global r = 0
    @pragma "omp teams loop order(concurrent) private(j) lastprivate(i) reduction(+: r) collapse(1)" for outer i in 0:N-1
        j = i - 4
        a[i+1] = j
        global r += j
    end
    @test i == N - 1
    for i in 0:N-1
        @test a[i+1] == i - 4
    end
    @test r == N * (N - 9) ÷ 2
end

main()
