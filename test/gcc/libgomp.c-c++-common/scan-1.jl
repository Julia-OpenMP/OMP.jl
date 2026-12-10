# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/scan-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 30
const M = 3

const a = zeros(Int, N, M)
const b = zeros(Int, N, M)
const c = zeros(Int, N, M)

function main()
    local x, y, shift
    j = 0
    for i in 0:N-1
        a[i+1, 1] = (i + 1) * 32
        a[i+1, 2] = (i + 1) * 17
        a[i+1, 3] = (i + 1) * 11
        b[i+1, 1] = (i + 1) * 7
        b[i+1, 2] = (i + 1) * 5
        b[i+1, 3] = (i + 1) * 3
    end

    x = 0
    @pragma "omp parallel for simd collapse(2) reduction(inscan, +: x) private(shift)" for i in 0:N-1
        for j in 0:M-1
            x += a[i+1, j+1]
            x += b[i+1, j+1]
            @pragma "omp scan inclusive(x)"
            shift = i + 29 * j
            c[i+1, j+1] = x + shift
        end
    end

    y = 0
    for i in 0:N-1
        for j in 0:M-1
            y += a[i+1, j+1] + b[i+1, j+1]
            @test c[i+1, j+1] == y + i + 29 * j
        end
    end
    @test x == y

    x = 0
    @pragma "omp parallel for simd collapse(2) reduction(inscan, +: x) private(shift)" for i in 0:N-1
        for j in 0:M-1
            shift = i + 29 * j
            c[i+1, j+1] = x + shift
            @pragma "omp scan exclusive(x)"
            x += a[i+1, j+1]
            x += b[i+1, j+1]
        end
    end

    y = 0
    for i in 0:N-1
        for j in 0:M-1
            @test c[i+1, j+1] == y + i + 29 * j
            y += a[i+1, j+1] + b[i+1, j+1]
        end
    end
    @test x == y
end

main()
