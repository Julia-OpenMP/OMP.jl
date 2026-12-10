# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/25261
using OMP, Test

function main()
    i = 5; l = 0
    foo() = i == 6
    bar() = i - 3

    omp_set_dynamic(0)

    @pragma "omp parallel if(foo()) num_threads(2)" if omp_get_num_threads() != 1
        @pragma "omp atomic" l += 1
    end

    @pragma "omp parallel for schedule(static, bar()) num_threads(2) reduction(|: l)" for j in 0:3
        if omp_get_thread_num() != (j >= 2)
            @pragma "omp atomic" l += 1
        end
    end

    i += 1

    @pragma "omp parallel if(foo()) num_threads(2)" if omp_get_num_threads() != 2
        @pragma "omp atomic" l += 1
    end

    @pragma "omp parallel for schedule(static, bar()) num_threads(2) reduction(|: l)" for j in 0:5
        if omp_get_thread_num() != (j >= 3)
            @pragma "omp atomic" l += 1
        end
    end

    @pragma "omp parallel num_threads(4) reduction(|: l)" if !foo() || bar() != 3
        @pragma "omp atomic" l += 1
    end

    i += 1

    @pragma "omp parallel num_threads(4) reduction(|: l)" if foo() || bar() != 4
        @pragma "omp atomic" l += 1
    end

    @test l == 0

    return 0
end

main()
