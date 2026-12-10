# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/reduction-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# C / C++'s logical AND and OR operators take any scalar argument
# which compares (un)equal to 0 - the result 1 or 0 and of type int.
#
# In this testcase, the int result is again converted to an integer complex
# type.
#
# While having a floating-point/complex array element with || and && can make
# sense, having a complex reduction variable is odd but valid.
#
# Test: int complex reduction variable + int complex array.
using OMP, Test

const N = 1024
const rcc = zeros(Complex{Cchar}, N)
const rcs = zeros(Complex{Cshort}, N)
const rci = zeros(Complex{Cint}, N)
const rcl = zeros(Complex{Clonglong}, N)

function reduction_or()
    orc::Complex{Cchar} = 0
    ors::Complex{Cshort} = 0
    ori::Complex{Cint} = 0
    orl::Complex{Clong} = 0

    @pragma "omp parallel reduction(||: orc)" for i in 0:N-1
        orc = orc != 0 || rcl[i+1] != 0
    end

    @pragma "omp parallel for reduction(||: ors)" for i in 0:N-1
        ors = ors != 0 || rci[i+1] != 0
    end

    @pragma "omp parallel for simd reduction(||: ori)" for i in 0:N-1
        ori = ori != 0 || rcs[i+1] != 0
    end

    @pragma "omp parallel loop reduction(||: orl)" for i in 0:N-1
        orl = orl != 0 || rcc[i+1] != 0
    end

    return Int(real(orc + ors + ori + orl) + imag(orc + ors + ori + orl))
end

function reduction_or_teams()
    orc::Complex{Cchar} = 0
    ors::Complex{Cshort} = 0
    ori::Complex{Cint} = 0
    orl::Complex{Clong} = 0

    @pragma "omp teams distribute parallel for reduction(||: orc)" for i in 0:N-1
        orc = orc != 0 || rcc[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(||: ors)" for i in 0:N-1
        ors = ors != 0 || rcs[i+1] != 0
    end

    @pragma "omp teams distribute parallel for reduction(||: ori)" for i in 0:N-1
        ori = ori != 0 || rci[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(||: orl)" for i in 0:N-1
        orl = orl != 0 || rcl[i+1] != 0
    end

    return Int(real(orc + ors + ori + orl) + imag(orc + ors + ori + orl))
end

function reduction_and()
    andc::Complex{Cchar} = 1
    ands::Complex{Cshort} = 1
    andi::Complex{Cint} = 1
    andl::Complex{Clong} = 1

    @pragma "omp parallel reduction(&&: andc)" for i in 0:N-1
        andc = andc != 0 && rcc[i+1] != 0
    end

    @pragma "omp parallel for reduction(&&: ands)" for i in 0:N-1
        ands = ands != 0 && rcs[i+1] != 0
    end

    @pragma "omp parallel for simd reduction(&&: andi)" for i in 0:N-1
        andi = andi != 0 && rci[i+1] != 0
    end

    @pragma "omp parallel loop reduction(&&: andl)" for i in 0:N-1
        andl = andl != 0 && rcl[i+1] != 0
    end

    return Int(real(andc + ands + andi + andl) +
               imag(andc + ands + andi + andl))
end

function reduction_and_teams()
    andc::Complex{Cchar} = 1
    ands::Complex{Cshort} = 1
    andi::Complex{Cint} = 1
    andl::Complex{Clong} = 1

    @pragma "omp teams distribute parallel for reduction(&&: andc)" for i in 0:N-1
        andc = andc != 0 && rcl[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(&&: ands)" for i in 0:N-1
        ands = ands != 0 && rci[i+1] != 0
    end

    @pragma "omp teams distribute parallel for reduction(&&: andi)" for i in 0:N-1
        andi = andi != 0 && rcs[i+1] != 0
    end

    @pragma "omp teams distribute parallel for simd reduction(&&: andl)" for i in 0:N-1
        andl = andl != 0 && rcc[i+1] != 0
    end

    return Int(real(andc + ands + andi + andl) +
               imag(andc + ands + andi + andl))
end

function main()
    for i in 0:N-1
        rcc[i+1] = 0
        rcs[i+1] = 0
        rci[i+1] = 0
        rcl[i+1] = 0
    end

    @test reduction_or() == 0
    @test reduction_or_teams() == 0
    @test reduction_and() == 0
    @test reduction_and_teams() == 0

    rcc[11] = 1.0
    rcs[16] = 1.0im
    rci[11] = 1.0
    rcl[16] = 1.0im

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 0
    @test reduction_and_teams() == 0

    for i in 0:N-1
        rcc[i+1] = 1
        rcs[i+1] = 1im
        rci[i+1] = 1
        rcl[i+1] = 1 + 1im
    end

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 4
    @test reduction_and_teams() == 4

    rcc[11] = 0.0
    rcs[16] = 0.0
    rci[11] = 0.0
    rcl[16] = 0.0

    @test reduction_or() == 4
    @test reduction_or_teams() == 4
    @test reduction_and() == 0
    @test reduction_and_teams() == 0
end

main()
