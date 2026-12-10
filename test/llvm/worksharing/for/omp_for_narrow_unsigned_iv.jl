# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_narrow_unsigned_iv.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Check that the number of iterations is computed correctly for loops with an
# unsigned loop variable that is narrower than the type of the upper bound,
# a non-unit step, and a lower bound smaller than the step - 1.
# See https://github.com/llvm/llvm-project/issues/70687.
using OMP, Test

const N = 13

# Julia ranges have one element type: the bounds are converted to the type of the loop variable
function test(n_rt::UInt64, step2_rt::UInt32, step4_rt::UInt32)
    n_ct = UInt64(N)
    fails = 0

    # Constant upper bound.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(0):UInt32(2):UInt32(n_ct - 1)
            count += 1
        end
        if count != 7
            fails += 1
        end
    end

    # Non-constant upper bound.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(0):UInt32(2):UInt32(n_rt - 1)
            count += 1
        end
        if count != 7
            fails += 1
        end
    end

    # Non-strict comparison, larger step. Avoid steps dividing 2^32-1, which
    # hide the wrap-around after truncation to 32 bits.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(1):UInt32(4):UInt32(n_rt)
            count += 1
        end
        if count != 4
            fails += 1
        end
    end

    # Non-constant step.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(0):step2_rt:UInt32(n_rt - 1)
            count += 1
        end
        if count != 7
            fails += 1
        end
    end

    # Non-constant step, non-strict comparison.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(1):step4_rt:UInt32(n_rt)
            count += 1
        end
        if count != 4
            fails += 1
        end
    end

    # Signed loop variable with an unsigned step: (Lower - Step + 1) is computed
    # in unsigned int.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in Int32(0):Int32(2):Int32(n_rt - 1)
            count += 1
        end
        if count != 7
            fails += 1
        end
    end

    # Increment written as subtraction of a negative step.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in UInt32(0):UInt32(-(-2)):UInt32(n_rt - 1)
            count += 1
        end
        if count != 7
            fails += 1
        end
    end

    # Lower bound with the top bit set must not be treated as negative.
    let
        count = 0
        @pragma "omp parallel for reduction(+ : count)" for i in 0x80000000:UInt32(UInt64(0x80000000) + N - 1)
            count += 1
        end
        if count != N
            fails += 1
        end
    end

    return fails
end

n = UInt64(N)
step2, step4 = UInt32(2), UInt32(4)
@test test(n, step2, step4) == 0
