# Translated to Julia from openmp/runtime/test/parallel/omp_parallel_reduction.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

const DOUBLE_DIGITS = 20  # dt^DOUBLE_DIGITS
const MAX_FACTOR = 10
const KNOWN_PRODUCT = 3628800  # 10!

function test_omp_parallel_reduction()
    dt = 0.5  # base of geometric row for + and - test
    rounding_error = 1.0e-9
    logics = Vector{Int}(undef, LOOPCOUNT)

    sum = 0
    dsum = 0.0
    product = 1
    logic_and = true
    logic_or = false
    bit_and = 1
    bit_or = 0
    exclusiv_bit_or = 0
    result = 0
    dt = 1.0 / 3.0
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2

    # Tests for integers
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(+: sum)" for i in 1:LOOPCOUNT
        sum = sum + i
    end

    if known_sum != sum
        result += 1
    end

    diff = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(-: diff)" for i in 1:LOOPCOUNT
        diff = diff - i
    end

    if diff != 0
        result += 1
    end

    # Tests for doubles
    dsum = 0.0
    dpt = 1.0
    for i in 0:DOUBLE_DIGITS-1
        dpt *= dt
    end
    dknown_sum = (1 - dpt) / (1 - dt)
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(+: dsum)" for i in 0:DOUBLE_DIGITS-1
        dsum += dt^i
    end

    if abs(dsum - dknown_sum) > rounding_error
        result += 1
    end

    dpt = 1.0

    for i in 0:DOUBLE_DIGITS-1
        dpt *= dt
    end
    ddiff = (1 - dpt) / (1 - dt)
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(-: ddiff)" for i in 0:DOUBLE_DIGITS-1
        ddiff -= dt^i
    end
    if abs(ddiff) > rounding_error
        result += 1
    end

    # Tests for product of integers
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(*: product)" for i in 1:MAX_FACTOR
        product *= i
    end

    known_product = KNOWN_PRODUCT
    if known_product != product
        result += 1
    end

    # Tests for logical and
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 1
    end

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(&&: logic_and)" for i in 0:LOOPCOUNT-1
        logic_and = (logic_and && logics[i+1] != 0)
    end
    if !logic_and
        result += 1
    end

    logic_and = true
    logics[LOOPCOUNT÷2+1] = 0

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(&&: logic_and)" for i in 0:LOOPCOUNT-1
        logic_and = logic_and && logics[i+1] != 0
    end
    if logic_and
        result += 1
    end

    # Tests for logical or
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(||: logic_or)" for i in 0:LOOPCOUNT-1
        logic_or = logic_or || logics[i+1] != 0
    end
    if logic_or
        result += 1
    end
    logic_or = false
    logics[LOOPCOUNT÷2+1] = 1

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(||: logic_or)" for i in 0:LOOPCOUNT-1
        logic_or = logic_or || logics[i+1] != 0
    end
    if !logic_or
        result += 1
    end

    # Tests for bitwise and
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 1
    end

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(&: bit_and)" for i in 0:LOOPCOUNT-1
        bit_and = (bit_and & logics[i+1])
    end
    if bit_and == 0
        result += 1
    end

    bit_and = 1
    logics[LOOPCOUNT÷2+1] = 0

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(&: bit_and)" for i in 0:LOOPCOUNT-1
        bit_and = bit_and & logics[i+1]
    end
    if bit_and != 0
        result += 1
    end

    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    # Tests for bitwise or
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(|: bit_or)" for i in 0:LOOPCOUNT-1
        bit_or = bit_or | logics[i+1]
    end
    if bit_or != 0
        result += 1
    end
    bit_or = 0
    logics[LOOPCOUNT÷2+1] = 1

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(|: bit_or)" for i in 0:LOOPCOUNT-1
        bit_or = bit_or | logics[i+1]
    end
    if bit_or == 0
        result += 1
    end

    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    # Tests for bitwise xor
    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(^: exclusiv_bit_or)" for i in 0:LOOPCOUNT-1
        exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
    end
    if exclusiv_bit_or != 0
        result += 1
    end

    exclusiv_bit_or = 0
    logics[LOOPCOUNT÷2+1] = 1

    @pragma "omp parallel for schedule(dynamic, 1) private(i) reduction(^: exclusiv_bit_or)" for i in 0:LOOPCOUNT-1
        exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
    end
    if exclusiv_bit_or == 0
        result += 1
    end

    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_parallel_reduction()
end
