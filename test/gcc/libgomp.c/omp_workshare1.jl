# Translated to Julia from libgomp/testsuite/libgomp.c/omp_workshare1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# FILE: omp_workshare1.c
# DESCRIPTION:
#   OpenMP Example - Loop Work-sharing - C/C++ Version
#   In this example, the iterations of a loop are scheduled dynamically
#   across the team of threads.  A thread will perform CHUNK iterations
#   at a time before being scheduled for the next CHUNK of work.
# AUTHOR: Blaise Barney  5/99
# LAST REVISED: 04/06/05
using OMP, Test

const CHUNKSIZE = 10
const N = 100

function main()
    local nthreads, tid
    a = zeros(Float32, N); b = zeros(Float32, N); c = zeros(Float32, N)

    # Some initializations
    for i in 0:N-1
        a[i+1] = b[i+1] = i * 1.0
    end
    chunk = CHUNKSIZE

    @pragma "omp parallel shared(a, b, c, nthreads, chunk) private(i, tid)" begin
        tid = omp_get_thread_num()
        if tid == 0
            nthreads = omp_get_num_threads()
        end

        @pragma "omp for schedule(dynamic, chunk)" for i in 0:N-1
            c[i+1] = a[i+1] + b[i+1]
        end
    end  # end of parallel section

    return 0
end

main()
