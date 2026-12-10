# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function foo(j::Ref{Int})
    i = 5
    bar() = i + 1
    @pragma "omp sections" begin
        @pragma "omp section" begin
            if bar() != 6
                @pragma "omp atomic" j[] += 1
            end
        end
        @pragma "omp section" begin
            if bar() != 6
                @pragma "omp atomic" j[] += 1
            end
        end
    end
end

function main()
    j = Ref(0)
    @pragma "omp parallel num_threads(2)" foo(j)
    @test j[] == 0
    return 0
end

main()
