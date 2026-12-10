# Translated to Julia from libgomp/testsuite/libgomp.c/pr108459.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/108459
using OMP, Test

const a = zeros(Int8, 17, 17)

function foo(x, y)
    @pragma "omp for collapse(2)" for i in 1:16
        for j in i*x+y:16
            a[i+1, j+1] = 1
        end
    end
end

function main()
    @pragma "omp parallel" foo(1, 1)
    for i in 0:16
        for j in 0:16
            if i >= 1 && j >= i + 1
                @test a[i+1, j+1] == 1
                a[i+1, j+1] = 0
            else
                @test a[i+1, j+1] == 0
            end
        end
    end
    @pragma "omp parallel" foo(2, -2)
    for i in 0:16
        for j in 0:16
            if i >= 1 && j >= 2 * i - 2
                @test a[i+1, j+1] == 1
            else
                @test a[i+1, j+1] == 0
            end
        end
    end
    return 0
end

main()
