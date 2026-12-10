# Translated to Julia from libgomp/testsuite/libgomp.c/omp_reduction.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# FILE: omp_reduction.c
# DESCRIPTION:
#   OpenMP Example - Combined Parallel Loop Reduction - C/C++ Version
#   This example demonstrates a sum reduction within a combined parallel loop
#   construct.  Notice that default data element scoping is assumed - there
#   are no clauses specifying shared or private variables.  OpenMP will
#   automatically make loop index variables private within team threads, and
#   global variables shared.
# AUTHOR: Blaise Barney  5/99
# LAST REVISED: 04/06/05
using OMP, Test

function main()
    a = zeros(Float32, 100); b = zeros(Float32, 100)

    # Some initializations
    n = 100
    for i in 0:n-1
        a[i+1] = b[i+1] = i * 1.0
    end
    sum = 0.0f0

    @pragma "omp parallel for reduction(+: sum)" for i in 0:n-1
        sum = sum + (a[i+1] * b[i+1])
    end

    return 0
end

main()
