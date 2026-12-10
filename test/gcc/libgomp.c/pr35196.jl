# Translated to Julia from libgomp/testsuite/libgomp.c/pr35196.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/35196
using OMP, Test

function main()
    local i, j
    omp_set_dynamic(0)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(static)" for outer i in 0:4
        j = i
    end
    # Julia's loop variable keeps the last value of its range, not C's past-the-end value
    @test !(i != 4 || j != 4)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(static, 2)" for outer i in 0:4
        j = i
    end
    @test !(i != 4 || j != 4)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(dynamic)" for outer i in 0:4
        j = i
    end
    @test !(i != 4 || j != 4)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(static)" for outer i in -12:3:20
        j = i
    end
    @test !(i != 18 || j != 18)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(static, 2)" for outer i in -12:3:20
        j = i
    end
    @test !(i != 18 || j != 18)
    @pragma "omp parallel for lastprivate(i, j) num_threads(8) schedule(dynamic, 3)" for outer i in -12:3:20
        j = i
    end
    @test !(i != 18 || j != 18)
    return 0
end

main()
