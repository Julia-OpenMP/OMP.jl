# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

j::Int = 0
f::Float32 = 0

function main()
    global j, f
    j = -10000
    f = 1024.0f0
    @pragma "omp parallel for reduction(min: f) reduction(max: j)" for i in 0:3
        if i == 0
            if j < -16
                j = -16
            end
        elseif i == 1
            if f > -2.0
                f = -2.0f0
            end
        elseif i == 2
            if j < 8
                j = 8
            end
            if f > 9.0
                f = 9.0f0
            end
        elseif i == 3
        end
    end
    @test j == 8 && f == -2.0
    return 0
end

main()
