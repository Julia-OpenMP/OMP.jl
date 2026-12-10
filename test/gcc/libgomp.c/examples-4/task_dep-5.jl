# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/task_dep-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 128
const BS = 16
const EPS = 0.000001

function matmul_depend(A, B, C)
    local ii, jj, kk
    for i in 0:BS:N-1
        for j in 0:BS:N-1
            for k in 0:BS:N-1
                # Note 1: i, j, k, A, B, C are firstprivate by default
                # Note 2: A, B and C are just pointers
                @pragma "omp task private(ii, jj, kk) depend(in: A[i+1:i+BS, k+1:k+BS], B[k+1:k+BS, j+1:j+BS]) depend(inout: C[i+1:i+BS, j+1:j+BS])" for ii in i:i+BS-1
                    for jj in j:j+BS-1
                        for kk in k:k+BS-1
                            C[ii+1, jj+1] = C[ii+1, jj+1] + A[ii+1, kk+1] * B[kk+1, jj+1]
                        end
                    end
                end
            end
        end
    end
end

function matmul_ref(A, B, C)
    for i in 0:N-1
        for j in 0:N-1
            for k in 0:N-1
                C[i+1, j+1] += A[i+1, k+1] * B[k+1, j+1]
            end
        end
    end
end

function init(A, B)
    s = -1
    for i in 0:N-1
        for j in 0:N-1
            A[i+1, j+1] = i * j * s
            B[i+1, j+1] = i + j
            s = -s
        end
    end
end

function init_zero(A, B)
    s = -1
    for i in 0:N-1
        for j in 0:N-1
            A[i+1, j+1] = 0
            B[i+1, j+1] = 0
        end
    end
end

function check(A, B)
    for i in 0:N-1
        for j in 0:N-1
            @test !(A[i+1, j+1] - B[i+1, j+1] > EPS || B[i+1, j+1] - A[i+1, j+1] > EPS)
        end
    end
end

function main()
    A, B = Matrix{Float32}(undef, N, N), Matrix{Float32}(undef, N, N)
    C, C_ref = Matrix{Float32}(undef, N, N), Matrix{Float32}(undef, N, N)

    init(A, B)
    init_zero(C, C_ref)

    matmul_depend(A, B, C)
    matmul_ref(A, B, C_ref)

    check(C, C_ref)
end

main()
