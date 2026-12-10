# Translated to Julia from libgomp/testsuite/libgomp.c/omp-parallel-for.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    a = 30

    @pragma "omp parallel for firstprivate(a) lastprivate(a) num_threads(2) schedule(static)" for i in 0:9
        a = a + i
    end

    # The thread that owns the last iteration will have computed
    # 30 + 5 + 6 + 7 + 8 + 9 = 65.
    @test a == 65

    return 0
end

main()
