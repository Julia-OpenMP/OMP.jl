# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    i = 5; l = 0
    foo() = i == 6
    bar() = i - 3

    omp_set_dynamic(0)

    @pragma "omp parallel if(foo()) num_threads(bar()) reduction(|: l)" if omp_get_num_threads() != 1
        l = 1
    end

    i += 1

    @pragma "omp parallel if(foo()) num_threads(bar()) reduction(|: l)" if omp_get_num_threads() != 3
        l = 1
    end

    i += 1

    @pragma "omp masked" if bar() != 4
        abort()
    end

    @pragma "omp single" begin
        if foo()
            abort()
        end
        i -= 1
        if !foo()
            abort()
        end
    end

    @test l == 0

    i = 8
    @pragma "omp atomic" l += bar()

    @test l == 5

    return 0
end

main()
@test aborts[] == 0
