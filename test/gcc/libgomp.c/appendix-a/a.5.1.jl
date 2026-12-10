# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.5.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    omp_set_dynamic(1)
    @pragma "omp parallel num_threads(10)" begin
        # do work here
    end
    return 0
end

main()
