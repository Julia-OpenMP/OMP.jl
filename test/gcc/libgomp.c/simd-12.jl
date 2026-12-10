# Translated to Julia from libgomp/testsuite/libgomp.c/simd-12.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    k, s = 0, 0
    @pragma "omp parallel" begin
        @pragma "omp for simd linear(k: 3) reduction(+: s) schedule(static, 16)" for i in 0:127
            k = k + 3
            s = s + k
        end
    end
    @test s == 128 * 129 ÷ 2 * 3
    return 0
end

main()
