# Translated to Julia from libgomp/testsuite/libgomp.c/critical-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test several constructs within a parallel.  At one point in development,
# the critical directive clobbered the shared clause of the parallel.
using OMP, Test

const N = 2000

function main()
    A = Vector{Int}(undef, N)
    nthreads = 0

    @pragma "omp parallel shared(A, nthreads)" begin
        @pragma "omp masked" nthreads = omp_get_num_threads()

        @pragma "omp for" for i in 0:N-1
            A[i+1] = 0
        end

        @pragma "omp critical" for i in 0:N-1
            A[i+1] += 1
        end
    end

    for i in 0:N-1
        @test A[i+1] == nthreads
    end

    return 0
end

main()
