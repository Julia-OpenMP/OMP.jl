# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i, j, k = 0, 0, ~0
    d = 1.0
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            i = 16
            k ⊻= 1 << 16
            d += 32.0
        end

        @pragma "omp for reduction(+: i) reduction(*: d) reduction(&: k) nowait" for l in 0:3
            if omp_get_num_threads() == 4 && (i != 0 || d != 1.0 || k != ~0)
                @pragma "omp atomic" j |= 1
            end

            if l == omp_get_thread_num()
                i = omp_get_thread_num()
                d = i + 1
                k = ~(1 << (2 * i))
            end
        end

        if omp_get_num_threads() == 4
            @pragma "omp barrier"
            if i != 16 + 0 + 1 + 2 + 3
                @pragma "omp atomic" j |= 2
            end
            if d != 33.0 * 1.0 * 2.0 * 3.0 * 4.0
                @pragma "omp atomic" j |= 4
            end
            if k != (~0 ⊻ 0x55 ⊻ (1 << 16))
                @pragma "omp atomic" j |= 8
            end
        end
    end

    @test j == 0
    return 0
end

main()
