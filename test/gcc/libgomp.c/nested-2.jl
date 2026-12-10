# Translated to Julia from libgomp/testsuite/libgomp.c/nested-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i = -1; j = -1

    omp_set_max_active_levels(1)  # omp_set_nested(0), removed in OpenMP 6.1
    omp_set_dynamic(0)
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            i = omp_get_thread_num() + omp_get_num_threads() * 256
            @pragma "omp parallel num_threads(2)" begin
                @pragma "omp single" begin
                    j = omp_get_thread_num() + omp_get_num_threads() * 256
                end
            end
        end
    end
    @test !(i < 4 * 256 || i >= 4 * 256 + 4)
    @test j == 256 + 0
    return 0
end

main()
