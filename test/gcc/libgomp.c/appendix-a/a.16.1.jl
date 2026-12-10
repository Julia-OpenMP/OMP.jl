# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.16.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

work1(i) = Float32(1.0 * i)

work2(i) = Float32(2.0 * i)

function a16(x, y, index, n)
    @pragma "omp parallel for shared(x, y, index, n)" for i in 0:n-1
        @pragma "omp atomic" x[index[i+1]+1] += work1(i)
        y[i+1] += work2(i)
    end
end

function main()
    x = Vector{Float32}(undef, 1000)
    y = Vector{Float32}(undef, 10000)
    index = Vector{Int}(undef, 10000)
    for i in 0:9999
        index[i+1] = i % 1000
        y[i+1] = 0.0
    end
    for i in 0:999
        x[i+1] = 0.0
    end
    a16(x, y, index, 10000)
    for i in 0:9
        println("x[$i] = $(x[i+1]), y[$i] = $(y[i+1])")
    end
    return 0
end

main()
