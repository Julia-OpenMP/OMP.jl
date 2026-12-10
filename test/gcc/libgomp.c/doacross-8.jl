# Translated to Julia from libgomp/testsuite/libgomp.c/doacross-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# The statement immediately before a doacross(sink: omp_cur_iteration - 1)
# construct in a loop nest with ordered(N) > collapse(M) must be executed
# in every iteration, not only in the first iteration of the inner loops.
using OMP, Test

const N = 8
const a = zeros(Int, N, N)
const c = zeros(Int, N, N)
const d = zeros(Int, N, N, N)
const e = zeros(Int, N, N, N)

function foo(n)
    @pragma "omp for ordered(2)" for i in 0:n-1
        for j in 0:n-1
            c[i+1, j+1] = i * n + j + 1
            @pragma "omp ordered doacross(sink: omp_cur_iteration - 1)"
            a[i+1, j+1] = c[i+1, j+1]
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
        end
    end
end

function bar(n)
    @pragma "omp for collapse(2) ordered(3)" for i in 0:n-1
        for j in 0:n-1
            for k in 0:n-1
                e[i+1, j+1, k+1] = (i * n + j) * n + k + 1
                @pragma "omp ordered doacross(sink: omp_cur_iteration - 1)"
                d[i+1, j+1, k+1] = e[i+1, j+1, k+1]
                @pragma "omp ordered doacross(source: omp_cur_iteration)"
            end
        end
    end
end

function main()
    @pragma "omp parallel num_threads(4)" begin
        foo(N)
        bar(N)
    end
    for i in 0:N-1
        for j in 0:N-1
            @test a[i+1, j+1] == i * N + j + 1 && c[i+1, j+1] == i * N + j + 1
            for k in 0:N-1
                @test d[i+1, j+1, k+1] == (i * N + j) * N + k + 1 &&
                      e[i+1, j+1, k+1] == (i * N + j) * N + k + 1
            end
        end
    end
end

main()
