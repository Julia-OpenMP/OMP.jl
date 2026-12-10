# Translated to Julia from libgomp/testsuite/libgomp.c/pr30494.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/30494
using OMP, Test

errors::Int = 0

function check(m, i, v, w)
    n = omp_get_thread_num()
    for j in 0:m-1
        if v[j+1] != j + n
            @pragma "omp atomic" global errors += 1
        end
    end
    for j in 0:m*3+i-1
        if w[j+1] != j + 10 + n
            @pragma "omp atomic" global errors += 1
        end
    end
end

function foo(n, m)
    @pragma "omp for" for i in 0:5
        v = Vector{Int}(undef, n); w = Vector{Int}(undef, n * 3 + i)
        for j in 0:n-1
            v[j+1] = j + omp_get_thread_num()
        end
        for j in 0:n*3+i-1
            w[j+1] = j + 10 + omp_get_thread_num()
        end
        check(m, i, v, w)
    end
    return 0
end

function bar(n, m)
    @pragma "omp parallel for num_threads(4)" for i in 0:5
        v = Vector{Int}(undef, n); w = Vector{Int}(undef, n * 3 + i)
        for j in 0:n-1
            v[j+1] = j + omp_get_thread_num()
        end
        for j in 0:n*3+i-1
            w[j+1] = j + 10 + omp_get_thread_num()
        end
        check(m, i, v, w)
    end
    return 0
end

function main()
    @pragma "omp parallel num_threads(3)" foo(128, 128)
    bar(256, 256)
    return 0
end

main()
