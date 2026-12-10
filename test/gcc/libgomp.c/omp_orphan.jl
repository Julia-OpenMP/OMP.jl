# Translated to Julia from libgomp/testsuite/libgomp.c/omp_orphan.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# FILE: omp_orphan.c
# DESCRIPTION:
#   OpenMP Example - Parallel region with an orphaned directive - C/C++ Version
#   This example demonstrates a dot product  being performed by an orphaned
#   loop reduction construct.  Scoping of the reduction variable is critical.
# AUTHOR: Blaise Barney  5/99
# LAST REVISED: 04/06/05
using OMP, Test

const VECLEN = 100

const a = zeros(Float32, VECLEN)
const b = zeros(Float32, VECLEN)
sum::Float32 = 0

function dotprod()
    tid = omp_get_thread_num()
    @pragma "omp for reduction(+: sum)" for i in 0:VECLEN-1
        global sum = sum + (a[i+1] * b[i+1])
    end

    return sum
end

function main()
    for i in 0:VECLEN-1
        a[i+1] = b[i+1] = 1.0 * i
    end
    global sum = 0.0

    @pragma "omp parallel" begin
        global sum = dotprod()
    end

    return 0
end

main()
