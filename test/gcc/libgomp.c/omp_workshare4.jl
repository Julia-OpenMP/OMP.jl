# Translated to Julia from libgomp/testsuite/libgomp.c/omp_workshare4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# OpenMP Example - Combined Parallel Loop Work-sharing - C/C++ Version
# FILE: omp_workshare4.c
# DESCRIPTION:
#   This is a corrected version of the omp_workshare3.c example. Corrections
#   include removing all statements between the parallel for construct and
#   the actual for loop, and introducing logic to preserve the ability to
#   query a thread's id and print it from inside the for loop.
# SOURCE: Blaise Barney  5/99
# LAST REVISED: 03/03/2002
using OMP, Test

const N = 50
const CHUNKSIZE = 5

function main()
    local tid
    a = zeros(Float32, N); b = zeros(Float32, N); c = zeros(Float32, N)

    # Some initializations
    for i in 0:N-1
        a[i+1] = b[i+1] = i * 1.0
    end
    chunk = CHUNKSIZE
    first_time = 'y'

    @pragma "omp parallel for shared(a, b, c, chunk) private(i, tid) schedule(static, chunk) firstprivate(first_time)" for i in 0:N-1
        if first_time == 'y'
            tid = omp_get_thread_num()
            first_time = 'n'
        end
        c[i+1] = a[i+1] + b[i+1]
    end

    return 0
end

main()
