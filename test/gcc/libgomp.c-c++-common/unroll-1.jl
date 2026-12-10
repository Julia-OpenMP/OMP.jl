# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/unroll-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# Julia's loop variables end at the last value of their range (C: past the end)
function compute_sum1()
    sum = 0
    local i, j

    @pragma "omp parallel for reduction(+: sum) lastprivate(j)" @pragma "omp unroll partial" for i in 3:9
        for outer j in -2:6
            sum += 1
        end
    end

    @test j == 6

    return sum
end

function compute_sum2()
    sum = 0
    local i, j

    @pragma "omp parallel for reduction(+: sum) lastprivate(j)" @pragma "omp unroll partial(5)" for i in 3:9
        for outer j in -2:6
            sum += 1
        end
    end

    @test j == 6

    return sum
end

function compute_sum3()
    sum = 0
    local i, j

    @pragma "omp parallel for reduction(+: sum) lastprivate(j)" @pragma "omp unroll partial(1)" for i in 3:9
        for outer j in -2:6
            sum += 1
        end
    end

    @test j == 6

    return sum
end

function main()
    @test compute_sum1() == 7 * 9

    @test compute_sum2() == 7 * 9

    @test compute_sum3() == 7 * 9
end

main()
