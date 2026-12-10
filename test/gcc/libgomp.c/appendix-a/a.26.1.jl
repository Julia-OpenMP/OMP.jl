# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.26.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i = 1
    j = 2
    @pragma "omp parallel private(i) firstprivate(j)" begin
        i = 3
        j = j + 2
    end
    println("$i $j")  # i and j are undefined
    return 0
end

main()
