# Translated to Julia from openmp/runtime/test/misc_bugs/simd_conservative_ordered.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function compare_float(x1::Float32, x2::Float32, scalar::Float32)
    diff = abs(x1 - x2)
    x1 = abs(x1)
    x2 = abs(x2)
    l = (x2 > x1) ? x2 : x1
    if diff <= l * scalar * eps(Float32)
        return 1
    else
        return 0
    end
end

const ARRAY_SIZE = 256

@noinline function initialization_loop(X::Matrix{Float32}, Y::Matrix{Float32})
    max = 1000.0f0
    Libc.srand()
    for r in 0:ARRAY_SIZE-1
        for c in 0:ARRAY_SIZE-1
            X[r+1, c+1] = Float32(Libc.rand(Float64)) * max
            Y[r+1, c+1] = X[r+1, c+1]
        end
    end
end

@noinline function omp_simd_loop(X::Matrix{Float32})
    for r in 1:ARRAY_SIZE-1
        for c in 1:ARRAY_SIZE-1
            @pragma "omp simd" for k in 2:ARRAY_SIZE-1
                @pragma "omp ordered simd" X[r+1, k+1] = X[r+1, k-2+1] + sin(Float32(r ÷ c))
            end
        end
    end
end

@noinline function comparison_loop(X::Matrix{Float32}, Y::Matrix{Float32})
    totalErrors_simd = 0
    scalar = 1.0f0
    for r in 1:ARRAY_SIZE-1
        for c in 1:ARRAY_SIZE-1
            for k in 2:ARRAY_SIZE-1
                Y[r+1, k+1] = Y[r+1, k-2+1] + sin(Float32(r ÷ c))
            end
        end
        # check row for simd update
        for k in 0:ARRAY_SIZE-1
            if compare_float(X[r+1, k+1], Y[r+1, k+1], scalar) == 0
                totalErrors_simd += 1
            end
        end
    end
    return totalErrors_simd
end

function main()
    X = zeros(Float32, ARRAY_SIZE, ARRAY_SIZE)
    Y = zeros(Float32, ARRAY_SIZE, ARRAY_SIZE)

    initialization_loop(X, Y)
    omp_simd_loop(X)
    totalErrors_simd = comparison_loop(X, Y)

    return totalErrors_simd
end

@test main() == 0
