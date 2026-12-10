# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/imperfect5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

inner_loop_count::Int = 0
intervening_code_count::Int = 0

function g(x, y)
    global inner_loop_count += 1
end

function foo(imax, jmax)
    j = 0

    @pragma "omp for collapse(2)" for i in 0:imax-1
        # All the intervening code at the same level must be executed
        # the same number of times.
        global intervening_code_count += 1
        for j in 0:jmax-1
            g(i, j)
        end
        # This is the outer j, not the one from the inner collapsed loop.
        j += 1
    end
    return j
end

function main()
    j = foo(5, 3)
    @test j == intervening_code_count
    @test inner_loop_count == 5 * 3
    @test !(intervening_code_count < 5 || intervening_code_count > 5 * 3)
end

main()
