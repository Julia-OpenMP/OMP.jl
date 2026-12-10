# Translated to Julia from libgomp/testsuite/libgomp.c/omp-loop02.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Orphaned work sharing.
using OMP, Test

const N = 10

function parloop(a)
    @pragma "omp for" for i in 0:N-1
        a[i+1] = i + 3
    end
end

function main()
    a = Vector{Int}(undef, N)

    @pragma "omp parallel shared(a)" begin
        parloop(a)
    end

    for i in 0:N-1
        @test a[i+1] == i + 3
    end

    return 0
end

main()
