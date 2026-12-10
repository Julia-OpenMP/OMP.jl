# Translated to Julia from libgomp/testsuite/libgomp.c/loop-10.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

i::Int = 8

function main()
    global i
    j = 7
    k = 0
    @pragma "omp for" for outer i in 0:9
    end
    @pragma "omp for" for outer j in 0:9
    end
    # OpenMP 3.0 newly guarantees that the original list items can't
    # be shared with the privatized omp for iterators, even when
    # the original list items are already private.
    @test i == 8 && j == 7
    @pragma "omp parallel private(i) reduction(+: k)" begin
        i = 6
        @pragma "omp for" for outer i in 0:9
        end
        k = (i != 6)
    end
    @test k == 0
end

main()
