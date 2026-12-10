# Translated to Julia from libgomp/testsuite/libgomp.c/omp-parallel-if.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function foo()
    return 10
end

function main()
    A = 0

    @pragma "omp parallel if(foo() > 10) shared(A)" begin
        A = omp_get_num_threads()
    end

    @test A == 1

    @pragma "omp parallel if(foo() == 10) num_threads(3) shared(A)" begin
        A = omp_get_num_threads()
    end

    @test A == 3

    @pragma "omp parallel if(foo() == 10) num_threads(foo()) shared(A)" begin
        A = omp_get_num_threads()
    end

    @test A == 10

    return 0
end

main()
