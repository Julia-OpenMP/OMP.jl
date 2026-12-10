# Translated to Julia from libgomp/testsuite/libgomp.c/pr32468.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/32468
using OMP, Test

function main()
    res = [-1, -1]
    omp_set_dynamic(0)
    omp_set_num_threads(4)
    @pragma "omp parallel" begin
        @pragma "omp sections" begin
            @pragma "omp section" begin
                res[1] = omp_get_num_threads() != 4
            end
            @pragma "omp section" begin
                res[2] = omp_get_num_threads() != 4
            end
        end
    end
    @test !(res[1] != 0 || res[2] != 0)
    return 0
end

main()
