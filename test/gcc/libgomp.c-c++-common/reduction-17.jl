# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/reduction-17.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/99928
using OMP, Test

const N = 64

function main()
    r = 0
    @pragma "omp teams distribute simd reduction(+: r)" for i in 0:N-1
        r += i
    end
    @test r == N * (N - 1) ÷ 2
end

main()
