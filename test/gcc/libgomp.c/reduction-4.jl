# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i, j, k, l = 0, 0, 0, 0
    @pragma "omp parallel num_threads(4) reduction(-: i) reduction(|: k) reduction(^: l)" begin
        if i != 0 || k != 0 || l != 0
            @pragma "omp atomic" j |= 1
        end

        if omp_get_num_threads() != 4
            @pragma "omp atomic" j |= 2
        end

        i = omp_get_thread_num()
        k = 1 << (2 * i)
        l = Int(0xea) << (3 * i)
    end

    @test (j & 1) == 0
    if (j & 2) == 0
        @test i == 0 + 1 + 2 + 3
        @test k == 0x55
        @test l == 0x1e93a
    end
    return 0
end

main()
