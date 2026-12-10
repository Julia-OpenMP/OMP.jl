# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/metadirective-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100

function f(a, run_parallel, run_static)
    is_parallel = 0
    is_static = 0

    @pragma "omp metadirective when(user={condition(run_parallel != 0)}: parallel)" begin
        if omp_in_parallel() != 0
            is_parallel = 1
        end

        @pragma "omp metadirective when(construct={parallel}, user={condition(run_static == 0)}: for schedule(guided) private(is_static)) when(construct={parallel}: for schedule(static))" for i in 0:N-1
            a[i+1] = i
            is_static = 1
        end
    end

    return (is_parallel << 1) | is_static
end

function main()
    a = Vector{Int}(undef, N)

    # is_static is always set if run_parallel is false.
    @test f(a, 0, 0) == 1

    @test f(a, 0, 1) == 1

    @test f(a, 1, 0) == 2

    @test f(a, 1, 1) == 3
end

main()
