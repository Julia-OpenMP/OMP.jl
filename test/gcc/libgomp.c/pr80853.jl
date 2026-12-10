# Translated to Julia from libgomp/testsuite/libgomp.c/pr80853.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/80853
using OMP, Test

function foo(p)
    @pragma "omp for reduction(+: p[1:4])" for i in 0:63
        p[1] += i
        p[2] += i ÷ 2
        p[3] += 2 * i
        p[4] += 3 * i
    end
end

function main()
    p = [0, 0, 0, 0]
    @pragma "omp parallel" foo(p)
    @test !(p[1] != 63 * 64 ÷ 2 ||
            p[2] != 31 * 32 ||
            p[3] != 63 * 64 ||
            p[4] != 3 * 63 * 64 ÷ 2)
    return 0
end

main()
