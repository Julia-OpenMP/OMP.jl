# Translated to Julia from libgomp/testsuite/libgomp.c/single-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i = 4
    @pragma "omp single copyprivate(i)" begin
        i = 6
    end
    @test i == 6
    return 0
end

main()
