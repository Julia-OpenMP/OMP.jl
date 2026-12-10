# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i, j, k = 0, 0, ~0
    d = 1.0
    @pragma "omp parallel num_threads(4) reduction(+: i) reduction(*: d) reduction(&: k)" begin
        if i != 0 || d != 1.0 || k != ~0
            @pragma "omp atomic" j |= 1
        end

        if omp_get_num_threads() != 4
            @pragma "omp atomic" j |= 2
        end

        i = omp_get_thread_num()
        d = i + 1
        k = ~(1 << (2 * i))
    end

    @test (j & 1) == 0
    if (j & 2) == 0
        @test i == 0 + 1 + 2 + 3
        @test d == 1.0 * 2.0 * 3.0 * 4.0
        @test k == (~0 ⊻ 0x55)
    end
    return 0
end

main()
