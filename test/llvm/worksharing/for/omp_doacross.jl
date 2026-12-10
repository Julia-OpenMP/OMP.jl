# Translated to Julia from openmp/runtime/test/worksharing/for/omp_doacross.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

const N = 750

function test_doacross()
    # Allocate and zero out the matrix
    m = Vector{Int}(undef, N * N)
    for i in 0:N-1
        for j in 0:N-1
            m[i * N + j + 1] = 0
        end
    end
    # Have first row and column be 0, 1, 2, 3, etc.
    for i in 0:N-1
        m[i * N + 1] = i
    end
    for j in 0:N-1
        m[j + 1] = j
    end
    # Perform wavefront which results in matrix:
    # 0 1 2 3 4
    # 1 2 3 4 5
    # 2 3 4 5 6
    # 3 4 5 6 7
    # 4 5 6 7 8
    @pragma "omp parallel shared(m)" begin
        @pragma "omp for ordered(2)" for row in 1:N-1
            for col in 1:N-1
                @pragma "omp ordered doacross(sink: row - 1, col) doacross(sink: row, col - 1)"
                m[row * N + col + 1] = m[(row - 1) * N + col + 1] + m[row * N + (col - 1) + 1] -
                                       m[(row - 1) * N + (col - 1) + 1]
                @pragma "omp ordered doacross(source: omp_cur_iteration)"
            end
        end
    end

    # Check the bottom right element to see if iteration dependencies were held
    retval = (m[(N - 1) * N + N - 1 + 1] == 2 * (N - 1))
    return retval
end

if omp_get_max_threads() < 2
    omp_set_num_threads(4)
end
for _ in 1:REPETITIONS
    @test test_doacross()
end
