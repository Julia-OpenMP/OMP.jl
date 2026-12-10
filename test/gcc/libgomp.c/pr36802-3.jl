# Translated to Julia from libgomp/testsuite/libgomp.c/pr36802-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/36802
using OMP, Test

q::Int = 0

function foo(k)
    i = 6; n = 0
    omp_set_dynamic(0)
    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1), removed in OpenMP 6.1
    @pragma "omp parallel shared(i) num_threads(3)" begin
        if omp_get_num_threads() != 3
            @pragma "omp atomic" n += 1
        else
            @pragma "omp for" for l in 0:2
                if k == 0
                    @pragma "omp parallel shared(i) num_threads(4)" begin
                        if omp_get_num_threads() != 4
                            @pragma "omp atomic" n += 1
                        end
                        @pragma "omp critical" i += 1
                    end
                else
                    @pragma "omp atomic" global q += i
                end
            end
        end
    end
    @test !(n == 0 && i != 6 + 3 * 4)
    return 0
end

function main()
    foo(0)
    return 0
end

main()
