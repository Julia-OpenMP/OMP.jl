# Translated to Julia from libgomp/testsuite/libgomp.c/pr33880.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/33880
using OMP, Test

function test1()
    i = 0; j = 0
    function bar()
        i += 1
        j += 1
    end
    bar()
    @pragma "omp parallel for num_threads(4)" for i in 0:99
        @pragma "omp atomic" j += 1
    end
    @test j == 101
    @pragma "omp parallel for lastprivate(i) num_threads(2)" for outer i in 0:99
        @pragma "omp atomic" j += 1
    end
    # Julia's loop variables keep the last value of their range, not C's past-the-end value
    @test i == 99
    i = 3
    bar()
    @test j == 202
    @test i == 4
end

function test2()
    i = -1; j = 99; l = 9; m = 0
    function bar()
        i += 1
        j += 1
        l += 1
        m += 1
    end
    bar()
    @pragma "omp parallel for num_threads(4)" for k in i:l:j-1
        @pragma "omp atomic" m += 1
    end
    bar()
    @test !(i != 1 || j != 101 || l != 11 || m != 12)
end

function test3()
    local i, j, k, l, m
    function bar()
        @pragma "omp parallel for num_threads(4)" for i in j:l:k-1
            @pragma "omp atomic" m += 1
        end
    end
    function baz()
        @pragma "omp parallel for num_threads(2) lastprivate(i)" for outer i in j:l÷2:k*2-1
            @pragma "omp atomic" m += 1
        end
    end
    i = 7
    j = 0
    k = 100
    l = 2
    m = 0
    bar()
    @test !(j != 0 || k != 100 || l != 2 || m != 50)
    baz()
    @test !(i != 199 || j != 0 || k != 100 || l != 2 || m != 250)
end

function test4()
    local i, j, k, l
    m = 0
    foo() = j
    bar() = k
    baz() = l
    j = 0
    k = 1000
    l = 2
    @pragma "omp parallel for num_threads(8) lastprivate(i)" for outer i in foo():baz():bar()-1
        @pragma "omp atomic" m += 1
    end
    @test !(i != 998 || m != 500 || j != 0 || k != 1000 || l != 2)
end

function main()
    test1()
    test2()
    test3()
    test4()
    return 0
end

main()
