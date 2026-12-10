# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

j::Int = 0

function main()
    global j
    local i
    nested() = (i = 0)
    @pragma "omp parallel for lastprivate(i)" for outer i in 0:3:49
    end
    # Julia's loop variables keep the last value of their range, not C's past-the-end value
    @test i == 48
    @pragma "omp parallel for lastprivate(j)" for outer j in -50:7:69
    end
    @test j == 69
    return 0
end

main()
