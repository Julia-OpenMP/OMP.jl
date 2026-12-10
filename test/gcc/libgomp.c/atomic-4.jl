# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR middle-end/35611
using OMP, Test

function main()
    d = 0.0
    @pragma "omp parallel for shared(d)" for i in 0:999
        @pragma "omp atomic" d += 1.0
    end
    @test d == 1000.0
    return 0
end

main()
