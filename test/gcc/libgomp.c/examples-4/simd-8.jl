# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const EPS = 0.005

const P = zeros(Int, 1000)
const A = zeros(Float32, 1000)

function do_work(arr)
    pri = 0.0f0

    @pragma "omp simd lastprivate(pri)" for i in 0:998
        j = P[i+1]

        pri = 0.5f0
        if j % 2 == 0
            pri = A[j+1+1] + arr[i+1]
        end
        A[j+1] = pri * 1.5f0
        pri = pri + A[j+1]
    end

    return pri
end

function main()
    arr = Vector{Float32}(undef, 1000)

    for i in 0:999
        P[i+1] = i
        A[i+1] = i * 1.5f0
        arr[i+1] = i * 1.8f0
    end

    pri = do_work(arr)

    diff = Float32(pri - 8237.25)

    @test !(diff > EPS || -diff > EPS)
end

main()
