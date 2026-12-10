# Translated to Julia from libgomp/testsuite/libgomp.c/task-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

e::Int = 0

@noinline function baz(i, p, j, q)
    global e
    if p[1] != 1 || p[i+1] != 3 || q[1] != 2 || q[j+1] != 4
        @pragma "omp atomic" e += 1
    end
end

@noinline function foo(i, j)
    p = zeros(Int, i + 1)
    q = zeros(Int, j + 1)
    p[1] = 1
    p[i+1] = 3
    q[1] = 2
    q[j+1] = 4
    @pragma "omp task firstprivate(p, q)" baz(i, p, j, q)
end

function main()
    @pragma "omp parallel num_threads(4)" foo(5 + omp_get_thread_num(), 7 + omp_get_thread_num())
    @test e == 0
end

main()
