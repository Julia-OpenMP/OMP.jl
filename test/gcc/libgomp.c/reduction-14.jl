# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-14.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

mutable struct A
    t::Int
end
mutable struct B
    t::Cchar
end
mutable struct C
    t::UInt64
end
mutable struct D
    t::Int
end
function add(x::B, y::B)
    x.t += y.t
end
function zero(x::B)
    x.t = 0
end
function orit(x::C, y::C)
    y.t |= x.t
end
@pragma "omp declare reduction((+) : A) combiner(omp_out.t += omp_in.t)"
@pragma "omp declare reduction((+) : B) combiner(add(omp_out, omp_in)) initializer(zero(omp_priv))"
@pragma "omp declare reduction((*) : A) combiner(omp_out.t *= omp_in.t) initializer(omp_priv = A(1))"
@pragma "omp declare reduction((|) : C) combiner(orit(omp_in, omp_out))"
@pragma "omp declare reduction((&) : D) combiner(omp_out.t = omp_out.t & omp_in.t) initializer(omp_priv = D(~0))"
@pragma "omp declare reduction(maxb : Cshort) combiner(omp_out = omp_in > omp_out ? omp_in : omp_out) initializer(omp_priv = -6)"

const z = [B(0) for i in 1:10]

# the pointer x is the array x with offset xo
function foo(x, xo, y, w, p1, p2, p3, p4, p5, p6, p7, s, t)
    a = Vector{C}(undef, p7 + 4)
    b = Vector{Cshort}(undef, p7)
    for i in 0:p7+3
        if i < p7
            b[i+1] = -6
        end
        a[i+1] = C(0)
    end
    @pragma "omp parallel for reduction(+: x[xo:xo+p1, 1:p2, :], z[t+3:t+2+p3]) reduction(*: y[-s+1:-s+p4]) reduction(|: a[s+4:s+3+p5]) reduction(&: w[s+2:s+p6, t+1:t+p6]) reduction(maxb: b[3:end])" for i in 0:127
        x[xo + i ÷ 64, i % 3 + 1, ((i ÷ 4) & 1) + 1].t += i
        if (i & 15) == 1
            y[2].t *= 3
        end
        if (i & 31) == 2
            y[3].t *= 7
        end
        if (i & 63) == 3
            y[4].t *= 17
        end
        z[i ÷ 32 + 3].t += i & 3
        if i < 4
            z[i+3].t += i
        end
        a[i ÷ 32 + 3].t |= UInt64(1) << (i & 30)
        w[1, (i & 1) + 1].t &= ~(1 << (i ÷ 17 * 3))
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
        @test a[i+1].t == ((i < 6 && i >= 2) ? 0x55555555 : 0)
    end
    @test b[1] == -6 && b[2] == -6 && b[3] == 22 && b[4] == 84 && b[5] == 127
end

function main()
    a = [A(0) for i in 1:4, j in 1:3, k in 1:2]
    a2 = permutedims(reshape([0, 0, 0, 0, 0, 0,
                              312, 381, 295, 356, 337, 335,
                              1041, 975, 1016, 1085, 935, 1060,
                              0, 0, 0, 0, 0, 0], 2, 3, 4), (3, 2, 1))
    y = [A(0), A(1), A(1), A(1), A(0)]
    y2 = [0, 6561, 2401, 289, 0]
    z2 = Cchar[0, 0, 48, 49, 50, 51, 0, 0, 0, 0]
    w = [D(~0) for i in 1:1, j in 1:2]
    foo(a, 2, y, w, 1, 3, 4, 3, 4, 2, 5, -1, 0)
    for i in 0:3
        for j in 0:2
            for k in 0:1
                @test a[i+1, j+1, k+1].t == a2[i+1, j+1, k+1]
            end
        end
    end
    for i in 0:4
        @test y[i+1].t == y2[i+1]
    end
    for i in 0:9
        @test z[i+1].t == z2[i+1]
    end
    @test w[1, 1].t == ~Int(0x249249) && w[1, 2].t == ~Int(0x249249)
    return 0
end

main()
