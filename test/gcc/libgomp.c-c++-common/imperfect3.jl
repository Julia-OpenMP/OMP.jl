# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/imperfect3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Like imperfect2.c, but includes bindings in the blocks.
using OMP, Test

const f1count = zeros(Int, 3)
const f2count = zeros(Int, 3)
const g1count = zeros(Int, 3)
const g2count = zeros(Int, 3)

function f1(depth, iter)
    f1count[depth+1] += 1
    return iter
end

function f2(depth, iter)
    f2count[depth+1] += 1
    return iter
end

function g1(depth, iter)
    g1count[depth+1] += 1
    return iter
end

function g2(depth, iter)
    g2count[depth+1] += 1
    return iter
end

function s1(a1, a2, a3)
    @pragma "omp for collapse(3)" for i in 0:a1-1
        local0 = 0
        f1(local0, i)
        begin
            g1(local0, i)
            for j in 0:a2-1
                local1 = 1
                f1(local1, j)
                begin
                    g1(local1, j)
                    for k in 0:a3-1
                        local2 = 2
                        f1(local2, k)
                        begin
                            g1(local2, k)
                            g2(local2, k)
                        end
                        f2(local2, k)
                    end
                    g2(local1, j)
                end
                f2(local1, j)
            end
            g2(local0, i)
        end
        f2(local0, i)
    end
end

function main()
    f1count[1] = 0
    f1count[2] = 0
    f1count[3] = 0
    f2count[1] = 0
    f2count[2] = 0
    f2count[3] = 0

    g1count[1] = 0
    g1count[2] = 0
    g1count[3] = 0
    g2count[1] = 0
    g2count[2] = 0
    g2count[3] = 0

    s1(3, 4, 5)

    # All intervening code at the same depth must be executed the same
    # number of times.
    @test f1count[1] == f2count[1]
    @test f1count[2] == f2count[2]
    @test f1count[3] == f2count[3]
    @test g1count[1] == f1count[1]
    @test g2count[1] == f1count[1]
    @test g1count[2] == f1count[2]
    @test g2count[2] == f1count[2]
    @test g1count[3] == f1count[3]
    @test g2count[3] == f1count[3]

    # Intervening code must be executed at least as many times as the loop
    # that encloses it.
    @test f1count[1] >= 3
    @test f1count[2] >= 3 * 4

    # Intervening code must not be executed more times than the number
    # of logical iterations.
    @test f1count[1] <= 3 * 4 * 5
    @test f1count[2] <= 3 * 4 * 5

    # Check that the innermost loop body is executed exactly the number
    # of logical iterations expected.
    @test f1count[3] == 3 * 4 * 5
end

main()
