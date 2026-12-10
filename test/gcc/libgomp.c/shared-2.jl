# Translated to Julia from libgomp/testsuite/libgomp.c/shared-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function parallel(a, b)
    local bad, LASTPRIV, LASTPRIV_SEC

    a = b = 3

    bad = 0

    @pragma "omp parallel firstprivate(a, b) shared(bad) num_threads(5)" begin
        if a != 3 || b != 3
            bad = 1
        end

        @pragma "omp for lastprivate(LASTPRIV)" for i in 0:9
            LASTPRIV = i
        end

        @pragma "omp sections lastprivate(LASTPRIV_SEC)" begin
            @pragma "omp section" begin
                LASTPRIV_SEC = 3
            end

            @pragma "omp section" begin
                LASTPRIV_SEC = 42
            end
        end
    end

    @test LASTPRIV == 9

    @test LASTPRIV_SEC == 42

    @test bad == 0
end

function main()
    parallel(1, 2)
    return 0
end

main()
