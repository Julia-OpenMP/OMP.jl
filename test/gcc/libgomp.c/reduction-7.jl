# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-7.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const z = zeros(Cchar, 10)

function foo(x, y, w)
    a = zeros(UInt64, 9)
    b = zeros(Cshort, 5)
    @pragma "omp parallel for reduction(+: x[1:2, :, 1:2], z[1:4]) reduction(*: y[1:3]) reduction(|: a[1:4]) reduction(&: w[1:1, 1:2]) reduction(max: b)" for i in 0:127
        x[i ÷ 64 + 1, i % 3 + 1, ((i ÷ 4) & 1) + 1] += i
        if (i & 15) == 1
            y[1] *= 3
        end
        if (i & 31) == 2
            y[2] *= 7
        end
        if (i & 63) == 3
            y[3] *= 17
        end
        z[i ÷ 32 + 1] += i & 3
        if i < 4
            z[i+1] += i
        end
        a[i ÷ 32 + 1] |= UInt64(1) << (i & 30)
        w[1, (i & 1) + 1] &= ~(1 << (i ÷ 17 * 3))
        if i % 79 > b[1]
            b[1] = i % 79
        end
        if i % 13 > b[2]
            b[2] = i % 13
        end
        if i % 23 > b[3]
            b[3] = i % 23
        end
        if i % 85 > b[4]
            b[4] = i % 85
        end
        if i % 192 > b[5]
            b[5] = i % 192
        end
    end
    for i in 0:8
        @test a[i+1] == (i < 4 ? 0x55555555 : 0)
    end
    @test b[1] == 78 && b[2] == 12 && b[3] == 22 && b[4] == 84 && b[5] == 127
end

function main()
    a = zeros(Int, 4, 3, 2)
    a2 = permutedims(reshape([0, 0, 0, 0, 0, 0,
                              312, 381, 295, 356, 337, 335,
                              1041, 975, 1016, 1085, 935, 1060,
                              0, 0, 0, 0, 0, 0], 2, 3, 4), (3, 2, 1))
    y = [0, 1, 1, 1, 0]
    y2 = [0, 6561, 2401, 289, 0]
    z2 = Cchar[48, 49, 50, 51, 0, 0, 0, 0, 0, 0]
    w = fill(~0, 1, 2)
    foo(view(a, 2:4, :, :), view(y, 2:5), w)
    @test a == a2 && y == y2 && z == z2 && w[1, 1] == ~Int(0x249249) && w[1, 2] == ~Int(0x249249)
    return 0
end

main()
