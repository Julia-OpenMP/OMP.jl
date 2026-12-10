# Translated to Julia from openmp/runtime/test/worksharing/for/omp_scan_inscan_template.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Regression test for https://github.com/llvm/llvm-project/issues/191549
# Inscan reductions with non-dependent types inside function templates were
# rejected by Clang because the DSA stack was not populated in dependent
# contexts.  This test verifies runtime correctness of both exclusive and
# inclusive scans in template functions.
using OMP, Test

const N = 100

function test_exclusive(a::AbstractVector{T}, b::AbstractVector{T}) where {T}
    sum = 0
    @pragma "omp parallel for reduction(inscan, + : sum)" for i in 0:N-1
        a[i+1] = sum
        @pragma "omp scan exclusive(sum)"
        sum += b[i+1]
    end

    prefix = 0
    for i in 0:N-1
        if a[i+1] != prefix
            return false
        end
        prefix += b[i+1]
    end
    return true
end

function test_inclusive(a::AbstractVector{T}, b::AbstractVector{T}) where {T}
    sum = 0
    @pragma "omp parallel for reduction(inscan, + : sum)" for i in 0:N-1
        sum += b[i+1]
        @pragma "omp scan inclusive(sum)"
        a[i+1] = sum
    end

    prefix = 0
    for i in 0:N-1
        prefix += b[i+1]
        if a[i+1] != prefix
            return false
        end
    end
    return true
end

a = Vector{Int}(undef, N)
b = collect(1:N)  # std::iota(b, b + N, 1)

@test test_exclusive(a, b)
@test test_inclusive(a, b)
