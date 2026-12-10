# Translated to Julia from openmp/runtime/test/worksharing/sections/omp_sections_reduction.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

function test_omp_sections_reduction()
    dt = 0.5  # base of geometric row for + and - test
    rounding_error = 1.0e-9
    logics = Vector{Int}(undef, 1000)
    sum = 7
    dpt = 1.0
    dsum = 0.0
    product = 1
    logic_and = true
    bit_and = 1
    logic_or = false
    bit_or = 0
    exclusiv_bit_or = 0
    result = 0
    dt = 1.0 / 3.0

    known_sum = (999 * 1000) ÷ 2 + 7
    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(+:sum)" begin
            @pragma "omp section" begin
                for i in 1:299
                    sum = sum + i
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    sum = sum + i
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    sum = sum + i
                end
            end
        end
    end
    if known_sum != sum
        result += 1
    end

    diff = (999 * 1000) ÷ 2
    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(-:diff)" begin
            @pragma "omp section" begin
                for i in 1:299
                    diff = diff - i
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    diff = diff - i
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    diff = diff - i
                end
            end
        end
    end
    if diff != 0
        result += 1
    end

    for i in 0:19
        dpt *= dt
    end
    dknown_sum = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(+:dsum)" begin
            @pragma "omp section" begin
                for i in 0:5
                    dsum += dt^i
                end
            end
            @pragma "omp section" begin
                for i in 6:11
                    dsum += dt^i
                end
            end
            @pragma "omp section" begin
                for i in 12:19
                    dsum += dt^i
                end
            end
        end
    end
    if abs(dsum - dknown_sum) > rounding_error
        result += 1
    end

    dpt = 1.0
    for i in 0:19
        dpt *= dt
    end
    ddiff = (1 - dpt) / (1 - dt)
    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(-:ddiff)" begin
            @pragma "omp section" begin
                for i in 0:5
                    ddiff -= dt^i
                end
            end
            @pragma "omp section" begin
                for i in 6:11
                    ddiff -= dt^i
                end
            end
            @pragma "omp section" begin
                for i in 12:19
                    ddiff -= dt^i
                end
            end
        end
    end
    if abs(ddiff) > rounding_error
        result += 1
    end

    known_product = 3628800
    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(*:product)" begin
            @pragma "omp section" begin
                for i in 1:2
                    product *= i
                end
            end
            @pragma "omp section" begin
                for i in 3:6
                    product *= i
                end
            end
            @pragma "omp section" begin
                for i in 7:10
                    product *= i
                end
            end
        end
    end
    if known_product != product
        result += 1
    end

    for i in 0:999
        logics[i+1] = 1
    end

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(&&:logic_and)" begin
            @pragma "omp section" begin
                for i in 1:299
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
        end
    end
    if !logic_and
        result += 1
    end

    logic_and = true
    logics[502] = 0

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(&&:logic_and)" begin
            @pragma "omp section" begin
                for i in 1:299
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    logic_and = (logic_and && logics[i+1] != 0)
                end
            end
        end
    end
    if logic_and
        result += 1
    end

    for i in 0:999
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(||:logic_or)" begin
            @pragma "omp section" begin
                for i in 1:299
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
        end
    end
    if logic_or
        result += 1
    end

    logic_or = false
    logics[502] = 1

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(||:logic_or)" begin
            @pragma "omp section" begin
                for i in 1:299
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    logic_or = (logic_or || logics[i+1] != 0)
                end
            end
        end
    end
    if !logic_or
        result += 1
    end

    for i in 0:999
        logics[i+1] = 1
    end

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(&:bit_and)" begin
            @pragma "omp section" begin
                for i in 0:299
                    bit_and = (bit_and & logics[i+1])
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    bit_and = (bit_and & logics[i+1])
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    bit_and = (bit_and & logics[i+1])
                end
            end
        end
    end
    if bit_and == 0
        result += 1
    end

    bit_and = 1
    logics[502] = 0

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(&:bit_and)" begin
            @pragma "omp section" begin
                for i in 0:299
                    bit_and = bit_and & logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    bit_and = bit_and & logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    bit_and = bit_and & logics[i+1]
                end
            end
        end
    end
    if bit_and != 0
        result += 1
    end

    for i in 0:999
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(|:bit_or)" begin
            @pragma "omp section" begin
                for i in 0:299
                    bit_or = bit_or | logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    bit_or = bit_or | logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    bit_or = bit_or | logics[i+1]
                end
            end
        end
    end
    if bit_or != 0
        result += 1
    end

    bit_or = 0
    logics[502] = 1

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(|:bit_or)" begin
            @pragma "omp section" begin
                for i in 0:299
                    bit_or = bit_or | logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    bit_or = bit_or | logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    bit_or = bit_or | logics[i+1]
                end
            end
        end
    end
    if bit_or == 0
        result += 1
    end

    for i in 0:999
        logics[i+1] = 0
    end

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(^:exclusiv_bit_or)" begin
            @pragma "omp section" begin
                for i in 0:299
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
        end
    end
    if exclusiv_bit_or != 0
        result += 1
    end

    exclusiv_bit_or = 0
    logics[502] = 1

    @pragma "omp parallel" begin
        @pragma "omp sections private(i) reduction(^:exclusiv_bit_or)" begin
            @pragma "omp section" begin
                for i in 0:299
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 300:699
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
            @pragma "omp section" begin
                for i in 700:999
                    exclusiv_bit_or = exclusiv_bit_or ⊻ logics[i+1]
                end
            end
        end
    end
    if exclusiv_bit_or == 0
        result += 1
    end

    return result == 0
end

for _ in 1:REPETITIONS
    @test test_omp_sections_reduction()
end
