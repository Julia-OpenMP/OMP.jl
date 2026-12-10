# Translated to Julia from libgomp/testsuite/libgomp.c/pr70680-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/70680
using OMP, Test

# Julia's loop variables keep the last value of their range, not C's past-the-end value
v::Int = 0

function f1()
    i = 0; j = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd collapse(2)" for outer i in 0:9
            for outer j in 0:9
            end
        end
        global v = i + j
    end
    @test !(i != 9 || j != 9)
end

function f2()
    i = 0; j = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd collapse(2)" for outer i in 0:9
            for outer j in 0:9
            end
        end
    end
    @test !(i != 9 || j != 9)
end

function f3()
    i = 0; j = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd collapse(2) lastprivate(i, j)" for outer i in 0:9
            for outer j in 0:9
            end
        end
        global v = i + j
    end
    @test !(i != 9 || j != 9)
end

function f4()
    i = 0; j = 0
    @pragma "omp task default(shared) if(false)" begin
        @pragma "omp simd collapse(2) lastprivate(i, j)" for outer i in 0:9
            for outer j in 0:9
            end
        end
    end
    @test !(i != 9 || j != 9)
end

function main()
    f1()
    @test v == 18
    global v += 1
    f2()
    f3()
    @test v == 18
    global v += 1
    f4()
    return 0
end

main()
