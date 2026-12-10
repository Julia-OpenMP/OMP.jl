# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-11.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const z = zeros(Cchar, 10)

# the pointer x is the array x with offset xo
function foo(x, xo, y, w, s, t)
    a = zeros(UInt64, 9)
    b = zeros(Cshort, 5)
    @pragma "omp parallel for reduction(+: x[xo:xo+1, :, 1:2], z[t+3:t+6]) reduction(*: y[-s+1:-s+3]) reduction(|: a[s+4:s+7]) reduction(&: w[s+2:s+2, t+1:t+2]) reduction(max: b[3:end])" for i in 0:127
        x[xo + i ÷ 64, i % 3 + 1, ((i ÷ 4) & 1) + 1] += i
        if (i & 15) == 1
            y[2] *= 3
        end
        if (i & 31) == 2
            y[3] *= 7
        end
        if (i & 63) == 3
            y[4] *= 17
        end
        z[i ÷ 32 + 3] += i & 3
        if i < 4
            z[i+3] += i
        end
        a[i ÷ 32 + 3] |= UInt64(1) << (i & 30)
        w[1, (i & 1) + 1] &= ~(1 << (i ÷ 17 * 3))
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
        @test a[i+1] == ((i < 6 && i >= 2) ? 0x55555555 : 0)
    end
    @test b[1] == 0 && b[2] == 0 && b[3] == 22 && b[4] == 84 && b[5] == 127
end

function main()
    a = zeros(Int, 4, 3, 2)
    a2 = permutedims(reshape([0, 0, 0, 0, 0, 0,
                              312, 381, 295, 356, 337, 335,
                              1041, 975, 1016, 1085, 935, 1060,
                              0, 0, 0, 0, 0, 0], 2, 3, 4), (3, 2, 1))
    y = [0, 1, 1, 1, 0]
    y2 = [0, 6561, 2401, 289, 0]
    z2 = Cchar[0, 0, 48, 49, 50, 51, 0, 0, 0, 0]
    w = fill(~0, 1, 2)
    foo(a, 2, y, w, -1, 0)
    @test a == a2 && y == y2 && z == z2 && w[1, 1] == ~Int(0x249249) && w[1, 2] == ~Int(0x249249)
    return 0
end

main()
