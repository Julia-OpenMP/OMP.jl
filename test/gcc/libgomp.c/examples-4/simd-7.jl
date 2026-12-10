# Translated to Julia from libgomp/testsuite/libgomp.c/examples-4/simd-7.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 30
const a, a_ref, b = zeros(Int, N), zeros(Int, N), zeros(Int, N)

@pragma "omp declare simd inbranch" function fib(n)
    if n <= 1
        return n
    else
        return fib(n - 1) + fib(n - 2)
    end
end

function fib_ref()
    a_ref[1] = 0
    a_ref[2] = 1

    for i in 2:N-1
        a_ref[i+1] = a_ref[i-2+1] + a_ref[i-1+1]
    end
end

function main()
    @pragma "omp simd" for i in 0:N-1
        b[i+1] = i
    end

    @pragma "omp simd" for i in 0:N-1
        a[i+1] = fib(b[i+1])
    end

    fib_ref()

    for i in 0:N-1
        @test a[i+1] == a_ref[i+1]
    end
end

main()
