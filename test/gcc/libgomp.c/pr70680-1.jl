# Translated to Julia from libgomp/testsuite/libgomp.c/pr70680-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/70680
using OMP, Test

# Julia's loop variables keep the last value of their range, not C's past-the-end value
v::Int = 0

function f1()
    i = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd" for outer i in 0:99
        end
        global v = i
    end
    @test i == 99
end

function f2()
    i = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd" for outer i in 0:99
        end
    end
    @test i == 99
end

function f3()
    i = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd linear(i: 1)" for outer i in 0:99
        end
        global v = i
    end
    @test i == 99
end

function f4()
    i = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd linear(i: 1)" for outer i in 0:99
        end
    end
    @test i == 99
end

function main()
    f1()
    @test v == 99
    global v += 1
    f2()
    f3()
    @test v == 99
    global v += 1
    f4()
    return 0
end

main()
