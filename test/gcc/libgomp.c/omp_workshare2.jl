# Translated to Julia from libgomp/testsuite/libgomp.c/omp_workshare2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# FILE: omp_workshare2.c
# DESCRIPTION:
#   OpenMP Example - Sections Work-sharing - C/C++ Version
#   In this example, the OpenMP SECTION directive is used to assign
#   different array operations to threads that execute a SECTION. Each
#   thread receives its own copy of the result array to work with.
# AUTHOR: Blaise Barney  5/99
# LAST REVISED: 04/06/05
using OMP, Test

const N = 50

function main()
    local nthreads, tid
    a = zeros(Float32, N); b = zeros(Float32, N); c = zeros(Float32, N)

    # Some initializations
    for i in 0:N-1
        a[i+1] = b[i+1] = i * 1.0
    end

    @pragma "omp parallel shared(a, b, nthreads) private(c, i, tid)" begin
        c = Vector{Float32}(undef, N)  # the thread's private copy of the C array
        tid = omp_get_thread_num()
        if tid == 0
            nthreads = omp_get_num_threads()
        end

        @pragma "omp sections nowait" begin
            @pragma "omp section" begin
                for i in 0:N-1
                    c[i+1] = a[i+1] + b[i+1]
                end
            end

            @pragma "omp section" begin
                for i in 0:N-1
                    c[i+1] = a[i+1] * b[i+1]
                end
            end
        end  # end of sections
    end  # end of parallel section

    return 0
end

main()
