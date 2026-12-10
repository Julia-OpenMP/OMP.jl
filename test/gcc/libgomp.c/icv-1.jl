# Translated to Julia from libgomp/testsuite/libgomp.c/icv-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    err = 0

    omp_set_num_threads(4)
    @test omp_get_max_threads() == 4
    @pragma "omp parallel reduction(|: err) num_threads(1)" begin
        if omp_get_max_threads() != 4
            err |= 1
        end
        omp_set_num_threads(6)
        @pragma "omp task if(0) shared(err)" begin
            if omp_get_max_threads() != 6
                err |= 2
            end
            omp_set_num_threads(5)
            if omp_get_max_threads() != 5
                err |= 4
            end
        end
        if omp_get_max_threads() != 6
            err |= 8
        end
    end
    @test err == 0
    @test omp_get_max_threads() == 4
end

main()
