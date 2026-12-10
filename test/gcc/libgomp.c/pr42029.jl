# Translated to Julia from libgomp/testsuite/libgomp.c/pr42029.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/42029
using OMP, Test

function main()
    c = Complex{Int}(0)

    @pragma "omp parallel for private(i) reduction(+: c)" for i in 0:7
        c += 1
    end

    @test c == 8
    return 0
end

main()
