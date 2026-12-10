# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_private_reduction.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

const N = 10
const INT_MAX = Int(typemax(Cint))
const INT_MIN = Int(typemin(Cint))

struct Sum
    val::Int
end
Sum() = Sum(0)
Base.:+(lhs::Sum, rhs::Sum) = Sum(lhs.val + rhs.val)
getValue(s::Sum) = s.val

# Declare OpenMP reduction
@pragma "omp declare reduction(sum_reduction : Sum) combiner(omp_out += omp_in) initializer(omp_priv = Sum(0))"

@pragma "omp declare reduction(sum_pctor_reduction : Sum) combiner(omp_out += omp_in) initializer(omp_priv = Sum(1))"  # non-default ctor

function checkUserDefinedReduction()
    final_result_udr = Sum(0)
    final_result_udr_pctor = Sum(1)
    array_sum = fill(Sum(), N)
    error_flag = 0
    expected_value = 0
    expected_value_pctor = 0
    for i in 0:N-1
        array_sum[i+1] = Sum(i)
        expected_value += i  # Calculate expected sum: 0 + 1 + ... + (N-1)
        expected_value_pctor += i
    end
    num_threads_for_pctor_calc = 4  #  num_threads(4)
    priv_initializer_val_pctor = 1  #  initializer(omp_priv = Sum(1))
    expected_value_pctor += num_threads_for_pctor_calc + priv_initializer_val_pctor
    @pragma "omp parallel num_threads(4) private(final_result_udr) private(final_result_udr_pctor)" begin
        @pragma "omp for reduction(sum_reduction : final_result_udr) reduction(sum_pctor_reduction : final_result_udr_pctor)" for i in 0:N-1
            final_result_udr += array_sum[i+1]
            final_result_udr_pctor += array_sum[i+1]
        end

        if getValue(final_result_udr) != expected_value ||
           getValue(final_result_udr_pctor) != expected_value_pctor
            error_flag += 1
        end
    end
    return error_flag
end

# int& out-parameters -> returned values
function performMinMaxRed()
    input_data = [7, 3, 12, 5, 8]
    n_size = length(input_data)
    min_val = INT_MAX
    max_val = INT_MIN
    @pragma "omp for reduction(original(private), min : min_val) reduction(original(private), max : max_val)" for i in 0:n_size-1
        if input_data[i+1] < min_val
            min_val = input_data[i+1]
        end
        if input_data[i+1] > max_val
            max_val = input_data[i+1]
        end
    end
    return min_val, max_val
end

function doComplexReduction(arr)
    result = ComplexF64(1, 0)

    @pragma "omp declare reduction((*) : ComplexF64) combiner(omp_out *= omp_in) initializer(omp_priv = ComplexF64(1, 0))"

    @pragma "omp for reduction(original(private), * : result)" for i in 0:N-1
        result *= arr[i+1]
    end

    return result
end

# int&/float& out-parameters -> returned values
function performReductions(n_elements, input_values)
    # private variables for this thread's reduction.
    sum_val_out = 0
    prod_val_out = 1
    float_sum_val_out = 0.0f0

    kPiValue = 3.14f0
    @pragma "omp for reduction(original(private), + : sum_val_out) reduction(original(private), * : prod_val_out) reduction(original(private), + : float_sum_val_out)" for i in 0:n_elements-1
        sum_val_out += input_values[i+1]
        prod_val_out *= (i + 1)
        float_sum_val_out += kPiValue
    end
    return sum_val_out, prod_val_out, float_sum_val_out
end

function main()
    input_array = Vector{Int}(undef, N)
    total_errors = 0
    kExpectedSum = 45  # Sum of 0..9
    kExpectedProd = 3628800  # 10!
    kExpectedFsum = 31.400000f0  # 3.14f * 10
    kTolerance = 1f-4
    kExpectedMin = 3
    kExpectedMax = 12
    arr = zeros(ComplexF64, N)
    kExpectedComplex = ComplexF64(1, 0)
    # Initialize the array
    for i in 1:N
        arr[i] = ComplexF64(1.0 + 0.1 * i, 0.5 * i)  # Avoid zero to prevent multiplication by zero
        kExpectedComplex *= arr[i]
    end

    for i in 0:N-1
        input_array[i+1] = i
    end
    @pragma "omp parallel num_threads(4)" begin
        t_sum_v, t_prod_v, t_fsum_v = performReductions(N, input_array)
        if t_sum_v != kExpectedSum
            total_errors += 1
        end
        if t_prod_v != kExpectedProd
            total_errors += 1
        end
        if abs(t_fsum_v - kExpectedFsum) > kTolerance
            total_errors += 1
        end
    end
    @pragma "omp parallel num_threads(4)" begin
        t_min_v, t_max_v = performMinMaxRed()
        if t_min_v != kExpectedMin
            total_errors += 1
        end
        if t_max_v != kExpectedMax
            total_errors += 1
        end
    end
    total_errors += checkUserDefinedReduction()
    @pragma "omp parallel num_threads(4)" begin
        result = ComplexF64(1, 0)
        result = doComplexReduction(arr)
        if abs(real(result) - real(kExpectedComplex)) > 1e-6 ||
           abs(imag(result) - imag(kExpectedComplex)) > 1e-6
            total_errors += 1
        end
    end

    return total_errors
end

@test main() == 0
