# Translated to Julia from openmp/runtime/test/atomic/omp_atomic.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../omp_testsuite.h.jl")

const DOUBLE_DIGITS = 20  # dt^DOUBLE_DIGITS
const MAX_FACTOR = 10
const KNOWN_PRODUCT = 3628800  # 10!

function test_omp_atomic()
    dsum = 0.0
    dt = 0.5  # base of geometric row for + and - test
    bit_and = 1
    bit_or = 0
    exclusiv_bit_or = 0
    result = 0
    rounding_error = 1.0e-9
    logicsArray = Vector{Int}(undef, LOOPCOUNT)
    logics = logicsArray

    sum = 0
    diff = 0
    product = 1

    # sum of integers test
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 1:LOOPCOUNT
            @pragma "omp atomic" sum += i
        end
    end
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    if known_sum != sum
        result += 1
    end

    # difference of integers test
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" diff -= i
        end
    end
    known_diff = ((LOOPCOUNT - 1) * LOOPCOUNT) ÷ 2 * -1
    if diff != known_diff
        result += 1
    end

    # sum of doubles test
    dsum = 0.0
    dpt = 1.0
    for j in 0:DOUBLE_DIGITS-1
        dpt *= dt
    end
    dknown_sum = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:DOUBLE_DIGITS-1
            @pragma "omp atomic" dsum += dt^i
        end
    end
    if dsum != dknown_sum && abs(dsum - dknown_sum) > rounding_error
        result += 1
    end

    # difference of doubles test
    dpt = 1.0
    for j in 0:DOUBLE_DIGITS-1
        dpt *= dt
    end
    ddiff = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:DOUBLE_DIGITS-1
            @pragma "omp atomic" ddiff -= dt^i
        end
    end
    if abs(ddiff) > rounding_error
        result += 1
    end

    # product of integers test
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 1:MAX_FACTOR
            @pragma "omp atomic" product *= i
        end
    end
    known_product = KNOWN_PRODUCT
    if known_product != product
        result += 1
    end

    # division of integers test
    product = KNOWN_PRODUCT
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 1:MAX_FACTOR
            @pragma "omp atomic" product ÷= i
        end
    end
    if product != 1
        result += 1
    end

    # division of doubles test
    div = 5.0e+5
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 1:MAX_FACTOR
            @pragma "omp atomic" div /= i
        end
    end
    if abs(div - 0.137787) >= 1.0e-4
        result += 1
    end

    # ++ test
    x = 0
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" x += 1
        end
    end
    if x != LOOPCOUNT
        result += 1
    end

    # -- test
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" x -= 1
        end
    end
    if x != 0
        result += 1
    end

    # bit-and test part 1
    for j in 0:LOOPCOUNT-1
        logics[j+1] = 1
    end
    bit_and = 1
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" bit_and &= logics[i+1]
        end
    end
    if bit_and == 0
        result += 1
    end

    # bit-and test part 2
    bit_and = 1
    logics[LOOPCOUNT÷2+1] = 0
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" bit_and &= logics[i+1]
        end
    end
    if bit_and != 0
        result += 1
    end

    # bit-or test part 1
    for j in 0:LOOPCOUNT-1
        logics[j+1] = 0
    end
    bit_or = 0
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" bit_or |= logics[i+1]
        end
    end
    if bit_or != 0
        result += 1
    end

    # bit-or test part 2
    bit_or = 0
    logics[LOOPCOUNT÷2+1] = 1
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" bit_or |= logics[i+1]
        end
    end
    if bit_or == 0
        result += 1
    end

    # bit-xor test part 1
    for j in 0:LOOPCOUNT-1
        logics[j+1] = 0
    end
    exclusiv_bit_or = 0
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" exclusiv_bit_or ⊻= logics[i+1]
        end
    end
    if exclusiv_bit_or != 0
        result += 1
    end

    # bit-xor test part 2
    exclusiv_bit_or = 0
    logics[LOOPCOUNT÷2+1] = 1
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" exclusiv_bit_or ⊻= logics[i+1]
        end
    end
    if exclusiv_bit_or == 0
        result += 1
    end

    # left shift test
    x = 1
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:9
            @pragma "omp atomic" x <<= 1
        end
    end
    if x != 1024
        result += 1
        x = 1024
    end

    # right shift test
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:9
            @pragma "omp atomic" x >>= 1
        end
    end
    if x != 1
        result += 1
    end

    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_atomic()
end
