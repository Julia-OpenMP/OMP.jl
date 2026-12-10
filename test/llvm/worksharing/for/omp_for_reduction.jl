# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_reduction.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

const DOUBLE_DIGITS = 20  # dt^DOUBLE_DIGITS
const MAX_FACTOR = 10
const KNOWN_PRODUCT = 3628800  # 10!

function test_omp_for_reduction()
    rounding_error = 1.0e-9  # over all rounding error to be
                             # ignored in the double tests
    result = 0
    logicsArray = Vector{Int}(undef, LOOPCOUNT)

    # Variables for integer tests
    sum = 0
    product = 1
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    # variabels for double tests
    dt = 1.0 / 3.0  # base of geometric row for + and - test
    dsum = 0.0
    # Variabeles for logic  tests
    logics = logicsArray
    logic_and = true
    logic_or = false
    # Variabeles for bit operators tests
    bit_and = 1
    bit_or = 0
    # Variables for exclusiv bit or
    exclusiv_bit_or = 0

    # Tests for integers

    # Testing integer addition
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(+:sum)" for j in 1:LOOPCOUNT
            sum = sum + j
        end
    end
    if known_sum != sum
        result += 1
    end

    # Testing integer subtracton
    diff = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(-:diff)" for j in 1:LOOPCOUNT
            diff = diff - j
        end
    end
    if diff != 0
        result += 1
    end

    # Testing integer multiplication
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(*:product)" for j in 1:MAX_FACTOR
            product *= j
        end
    end
    known_product = KNOWN_PRODUCT
    if known_product != product
        result += 1
    end

    # Tests for doubles

    # Testing double addition
    dsum = 0.0
    dpt = 1.0
    for i in 0:DOUBLE_DIGITS-1
        dpt *= dt
    end
    dknown_sum = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(+:dsum)" for j in 0:DOUBLE_DIGITS-1
            dsum += dt^j
        end
    end
    if abs(dsum - dknown_sum) > rounding_error
        result += 1
    end

    # Testing double subtraction
    ddiff = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(-:ddiff)" for j in 0:DOUBLE_DIGITS-1
            ddiff -= dt^j
        end
    end
    if abs(ddiff) > rounding_error
        result += 1
    end

    # Tests for logical values

    # Testing logic and
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 1
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(&&:logic_and)" for j in 0:LOOPCOUNT-1
            logic_and = (logic_and && logics[j+1] != 0)
        end
    end
    if !logic_and
        result += 1
    end

    logic_and = true
    logics[LOOPCOUNT ÷ 2 + 1] = 0

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(&&:logic_and)" for j in 0:LOOPCOUNT-1
            logic_and = logic_and && logics[j+1] != 0
        end
    end
    if logic_and
        result += 1
    end

    # Testing logic or
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(||:logic_or)" for j in 0:LOOPCOUNT-1
            logic_or = logic_or || logics[j+1] != 0
        end
    end
    if logic_or
        result += 1
    end

    logic_or = false
    logics[LOOPCOUNT ÷ 2 + 1] = 1

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(||:logic_or)" for j in 0:LOOPCOUNT-1
            logic_or = logic_or || logics[j+1] != 0
        end
    end
    if !logic_or
        result += 1
    end

    # Tests for bit values

    # Testing bit and
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 1
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(&:bit_and)" for j in 0:LOOPCOUNT-1
            bit_and = (bit_and & logics[j+1])
        end
    end
    if bit_and == 0
        result += 1
    end

    bit_and = 1
    logics[LOOPCOUNT ÷ 2 + 1] = 0

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(&:bit_and)" for j in 0:LOOPCOUNT-1
            bit_and = bit_and & logics[j+1]
        end
    end
    if bit_and != 0
        result += 1
    end

    # Testing bit or
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(|:bit_or)" for j in 0:LOOPCOUNT-1
            bit_or = bit_or | logics[j+1]
        end
    end
    if bit_or != 0
        result += 1
    end

    bit_or = 0
    logics[LOOPCOUNT ÷ 2 + 1] = 1

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(|:bit_or)" for j in 0:LOOPCOUNT-1
            bit_or = bit_or | logics[j+1]
        end
    end
    if bit_or == 0
        result += 1
    end

    # Testing exclusive bit or
    for i in 0:LOOPCOUNT-1
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(^:exclusiv_bit_or)" for j in 0:LOOPCOUNT-1
            exclusiv_bit_or = exclusiv_bit_or ⊻ logics[j+1]
        end
    end
    if exclusiv_bit_or != 0
        result += 1
    end

    exclusiv_bit_or = 0
    logics[LOOPCOUNT ÷ 2 + 1] = 1

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic,1) reduction(^:exclusiv_bit_or)" for j in 0:LOOPCOUNT-1
            exclusiv_bit_or = exclusiv_bit_or ⊻ logics[j+1]
        end
    end
    if exclusiv_bit_or == 0
        result += 1
    end

    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_for_reduction()
end
