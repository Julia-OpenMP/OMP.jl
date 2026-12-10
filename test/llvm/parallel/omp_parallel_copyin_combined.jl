# Translated to Julia from openmp/runtime/test/parallel/omp_parallel_copyin_combined.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const N = 100

x1::Int = 0
x2::Int = 0
x3::Int = 0
x4::Int = 0
x5::Int = 0
@pragma "omp threadprivate(x1, x2, x3, x4, x5)"

function test_omp_parallel_copyin()
    a = Vector{Int}(undef, N)
    global x1 = 1

    @pragma "omp parallel copyin(x1)" begin
        @pragma "omp for" for i in 0:N-1
            a[i+1] = i + x1
        end
    end

    sum = 0

    for i in 0:N-1
        sum += a[i+1]
    end

    return sum == ((99 + 2 * x1) * 100) ÷ 2
end

function test_omp_parallel_for_copyin()
    a = Vector{Int}(undef, N)
    global x2 = 2

    @pragma "omp parallel for copyin(x2)" for i in 0:N-1
        a[i+1] = i + x2
    end

    sum = 0

    for i in 0:N-1
        sum += a[i+1]
    end

    return sum == ((99 + 2 * x2) * 100) ÷ 2
end

function test_omp_parallel_for_simd_copyin()
    a = Vector{Int}(undef, N)
    global x3 = 3

    @pragma "omp parallel for simd copyin(x3)" for i in 0:N-1
        a[i+1] = i + x3
    end

    sum = 0

    for i in 0:N-1
        sum += a[i+1]
    end

    return sum == ((99 + 2 * x3) * 100) ÷ 2
end

function test_omp_parallel_sections_copyin()
    a = 0
    b = 0
    global x4 = 4

    @pragma "omp parallel sections copyin(x4)" begin
        @pragma "omp section" begin
            a = x4
        end

        @pragma "omp section" begin
            b = x4
        end
    end

    return a + b == x4 * 2
end

function test_omp_parallel_master_copyin()
    a = Vector{Int}(undef, N)
    global x5 = 5

    @pragma "omp parallel masked copyin(x5)" for i in 0:N-1
        a[i+1] = i + x5
    end

    sum = 0

    for i in 0:N-1
        sum += a[i+1]
    end

    return sum == ((99 + 2 * x5) * 100) ÷ 2
end

@test test_omp_parallel_copyin()
@test test_omp_parallel_for_copyin()
@test test_omp_parallel_for_simd_copyin()
@test test_omp_parallel_sections_copyin()
@test test_omp_parallel_master_copyin()
