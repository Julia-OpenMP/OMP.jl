# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/reduction-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# C / C++'s logical AND and OR operators take any scalar argument
# which compares (un)equal to 0 - the result 1 or 0 and of type int.
#
# In this testcase, the int result is again converted to a floating-poing
# or complex type.
#
# While having a floating-point/complex array element with || and && can make
# sense, having a non-integer/non-bool reduction variable is odd but valid.
#
# Test: FP reduction variable + FP array.
using OMP, Test

const N = 1024
const rcf = zeros(ComplexF32, N)
const rcd = zeros(ComplexF64, N)
const rf = zeros(Float32, N)
const rd = zeros(Float64, N)

function reduction_or()
    orf::Float32 = 0
    ord::Float64 = 0
    orfc::ComplexF32 = 0
    ordc::ComplexF64 = 0

    @pragma "omp parallel reduction(||: orf)" for i in 0:N-1
        orf = orf != 0 || rf[i+1] != 0
    end

    @pragma "omp parallel for reduction(||: ord)" for i in 0:N-1
        ord = ord != 0 || rcd[i+1] != 0
    end

    @pragma "omp parallel for simd reduction(||: orfc)" for i in 0:N-1
        orfc = orfc != 0 || rcf[i+1] != 0
    end

    @pragma "omp parallel loop reduction(||: ordc)" for i in 0:N-1
        ordc = ordc != 0 || rcd[i+1] != 0
    end

    return trunc(Int, orf + ord + real(orfc) + real(ordc))
end

function reduction_or_teams()
    orf::Float32 = 0
    ord::Float64 = 0
    orfc::ComplexF32 = 0
    ordc::ComplexF64 = 0

    @pragma "omp teams distribute parallel for reduction(||: orf)" for i in 0:N-1
        orf = orf != 0 || rf[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(||: ord)" for i in 0:N-1
        ord = ord != 0 || rcd[i+1] != 0
    end

    @pragma "omp teams distribute parallel for reduction(||: orfc)" for i in 0:N-1
        orfc = orfc != 0 || rcf[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(||: ordc)" for i in 0:N-1
        ordc = ordc != 0 || rcd[i+1] != 0
    end

    return trunc(Int, orf + ord + real(orfc) + real(ordc))
end

function reduction_and()
    andf::Float32 = 1
    andd::Float64 = 1
    andfc::ComplexF32 = 1
    anddc::ComplexF64 = 1

    @pragma "omp parallel reduction(&&: andf)" for i in 0:N-1
        andf = andf != 0 && rf[i+1] != 0
    end

    @pragma "omp parallel for reduction(&&: andd)" for i in 0:N-1
        andd = andd != 0 && rcd[i+1] != 0
    end

    @pragma "omp parallel for simd reduction(&&: andfc)" for i in 0:N-1
        andfc = andfc != 0 && rcf[i+1] != 0
    end

    @pragma "omp parallel loop reduction(&&: anddc)" for i in 0:N-1
        anddc = anddc != 0 && rcd[i+1] != 0
    end

    return trunc(Int, andf + andd + real(andfc) + real(anddc))
end

function reduction_and_teams()
    andf::Float32 = 1
    andd::Float64 = 1
    andfc::ComplexF32 = 1
    anddc::ComplexF64 = 1

    @pragma "omp teams distribute parallel for reduction(&&: andf)" for i in 0:N-1
        andf = andf != 0 && rf[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(&&: andd)" for i in 0:N-1
        andd = andd != 0 && rcd[i+1] != 0
    end

    @pragma "omp teams distribute parallel for reduction(&&: andfc)" for i in 0:N-1
        andfc = andfc != 0 && rcf[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(&&: anddc)" for i in 0:N-1
        anddc = anddc != 0 && rcd[i+1] != 0
    end

    return trunc(Int, andf + andd + real(andfc) + real(anddc))
end

function main()
    for i in 0:N-1
        rf[i+1] = 0
        rd[i+1] = 0
        rcf[i+1] = 0
        rcd[i+1] = 0
    end

    @test reduction_or() == 0
    @test reduction_or_teams() == 0
    @test reduction_and() == 0
    @test reduction_and_teams() == 0

    rf[10+1] = 1.0
    rd[15+1] = 1.0
    rcf[10+1] = 1.0
    rcd[15+1] = 1.0im

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 0
    @test reduction_and_teams() == 0

    for i in 0:N-1
        rf[i+1] = 1
        rd[i+1] = 1
        rcf[i+1] = 1
        rcd[i+1] = 1
    end

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 4
    @test reduction_and_teams() == 4

    rf[10+1] = 0.0
    rd[15+1] = 0.0
    rcf[10+1] = 0.0
    rcd[15+1] = 0.0

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 0
    @test reduction_and_teams() == 0
end

main()
