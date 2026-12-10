# Translated to Julia from libgomp/testsuite/libgomp.c/omp_matvec.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# OpenMP Example - Matrix-vector multiplication - C/C++ Version
# FILE: omp_matvec.c
# DESCRIPTION:
#   This example multiplies all row i elements of matrix A with vector
#   element b(i) and stores the summed products in vector c(i).  A total is
#   maintained for the entire matrix.  Performed by using the OpenMP loop
#   work-sharing construct.  The update of the shared global total is
#   serialized by using the OpenMP critical directive.
# SOURCE: Blaise Barney  5/99
# LAST REVISED:
using OMP, Test

const SIZE = 10

function main()
    A = zeros(Float32, SIZE, SIZE); b = zeros(Float32, SIZE); c = zeros(Float32, SIZE)
    local tid

    # Initializations
    total = 0.0f0
    for i in 0:SIZE-1
        for j in 0:SIZE-1
            A[i+1, j+1] = (j + 1) * 1.0
        end
        b[i+1] = 1.0 * (i + 1)
        c[i+1] = 0.0
    end

    # Create a team of threads and scope variables
    @pragma "omp parallel shared(A, b, c, total) private(tid, i)" begin
        tid = omp_get_thread_num()

        # Loop work-sharing construct - distribute rows of matrix
        @pragma "omp for private(j)" for i in 0:SIZE-1
            for j in 0:SIZE-1
                c[i+1] += (A[i+1, j+1] * b[i+1])
            end

            # Update and display of running total must be serialized
            @pragma "omp critical" begin
                total = total + c[i+1]
            end
        end  # end of parallel i loop
    end  # end of parallel construct

    return 0
end

main()
