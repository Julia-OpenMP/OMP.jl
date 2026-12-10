# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr94366.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/94366
using OMP, Test

function main()
    a::Int = 2
    @pragma "omp parallel reduction(&&: a)" a = a != 0 && 1 != 0
    @test a != 0
    a = 4
    @pragma "omp parallel reduction(||: a)" a = a != 0 || 0 != 0
    @test a != 0
end

main()
