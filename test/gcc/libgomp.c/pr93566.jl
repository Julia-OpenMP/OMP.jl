# Translated to Julia from libgomp/testsuite/libgomp.c/pr93566.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR middle-end/93566
using OMP, Test

function foo(x)
    function nest()
        @pragma "omp parallel for reduction(+: x[1:10])" for i in 0:1023
            for j in 0:9
                x[j+1] += j * i
            end
        end
    end
    nest()
    for i in 0:9
        @test x[i+1] == 1023 * 1024 ÷ 2 * i
    end
end

function bar()
    x = zeros(Int, 10)
    function nest()
        @pragma "omp parallel for reduction(+: x[1:10])" for i in 0:1023
            for j in 0:9
                x[j+1] += j * i
            end
        end
    end
    nest()
    for i in 0:9
        @test x[i+1] == 1023 * 1024 ÷ 2 * i
    end
end

function baz()
    x = zeros(Int, 10)
    function nest()
        @pragma "omp parallel for reduction(+: x[3:7])" for i in 0:1023
            for j in 2:6
                x[j+1] += j * i
            end
        end
    end
    nest()
    for i in 2:6
        @test x[i+1] == 1023 * 1024 ÷ 2 * i
    end
end

# the pointer x is the array x with offset xo
function qux(x)
    xo = 0
    nest() = (xo += 1)
    nest()
    @pragma "omp parallel for reduction(+: x[xo+1:xo+9])" for i in 0:1023
        for j in 0:8
            x[xo+j+1] += j * i
        end
    end
    nest()
    for i in 0:8
        @test x[xo+i] == 1023 * 1024 ÷ 2 * i
    end
end

function quux()
    x = Vector{Int}(undef, 10)
    function nest()
        for i in 0:9
            x[i+1] = 0
        end
    end
    nest2(i) = x[i+1]
    nest()
    @pragma "omp parallel for reduction(+: x[1:7])" for i in 0:1023
        for j in 0:6
            x[j+1] += j * i
        end
    end
    for i in 0:6
        @test nest2(i) == 1023 * 1024 ÷ 2 * i
    end
end

function corge()
    x = Vector{Int}(undef, 10)
    function nest()
        for i in 0:9
            x[i+1] = 0
        end
    end
    nest2(i) = x[i+1]
    nest()
    @pragma "omp parallel for reduction(+: x[3:6])" for i in 0:1023
        for j in 2:5
            x[j+1] += j * i
        end
    end
    for i in 2:5
        @test nest2(i) == 1023 * 1024 ÷ 2 * i
    end
end

function main()
    a = zeros(Int, 10)
    foo(a)
    bar()
    baz()
    for i in 0:9
        a[i+1] = 0
    end
    qux(a)
    quux()
    corge()
    return 0
end

main()
