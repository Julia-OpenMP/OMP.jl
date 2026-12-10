# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    local i
    function foo()
        @pragma "omp masked" i += 8
    end
    i = 4
    foo()
    @test i == 12
    return 0
end

main()
