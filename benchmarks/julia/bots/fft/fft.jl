# BOTS fft: port of bots/omp-tasks/fft/{fft.c,fft.h,app-desc.h} (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :none || error("BOTS fft has no cut-off versions: BOTS_CUTOFF must be none, got $BOTS_CUTOFF")

const REAL = Float64

struct COMPLEX
    re::REAL
    im::REAL
end

# A C `COMPLEX *p` is an array and the index of `p[0]` in it (`in0`, `out0`, `ip`, `jp`, `kp`).
include(joinpath(@__DIR__, "codelets.jl"))

function compute_w_coefficients_leaf(n::Int, a::Int, b::Int, W::Vector{COMPLEX})
    twoPiOverN = 2.0 * 3.1415926535897932384626434 / n
    @inbounds for k in a:b
        c = cos(twoPiOverN * k)
        s = sin(twoPiOverN * k)
        W[k + 1] = COMPLEX(c, -s)
        W[n - k + 1] = COMPLEX(c, s)
    end
    return
end

function compute_w_coefficients(n::Int, a::Int, b::Int, W::Vector{COMPLEX})
    if b - a < 128
        compute_w_coefficients_leaf(n, a, b, W)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" compute_w_coefficients(n, a, ab, W)
        @pragma "omp task untied" compute_w_coefficients(n, ab + 1, b, W)
        @pragma "omp taskwait"
    end
    return
end

function compute_w_coefficients_seq(n::Int, a::Int, b::Int, W::Vector{COMPLEX})
    if b - a < 128
        compute_w_coefficients_leaf(n, a, b, W)
    else
        ab = (a + b) ÷ 2
        compute_w_coefficients_seq(n, a, ab, W)
        compute_w_coefficients_seq(n, ab + 1, b, W)
    end
    return
end

function factor(n::Int)
    n < 2 && return 1
    (n == 64 || n == 128 || n == 256 || n == 1024 || n == 2048 || n == 4096) && return 8
    (n & 15) == 0 && return 16
    (n & 7) == 0 && return 8
    (n & 3) == 0 && return 4
    (n & 1) == 0 && return 2
    for r in 3:2:n-1
        n % r == 0 && return r
    end
    return n
end

function unshuffle_leaf(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, r::Int, m::Int)
    r4 = r & ~3
    ip = in0 + a * r
    @inbounds for i in a:b-1
        jp = out0 + i
        j = 0
        while j < r4
            out[jp] = inp[ip]
            out[jp + m] = inp[ip + 1]
            out[jp + 2 * m] = inp[ip + 2]
            out[jp + 3 * m] = inp[ip + 3]
            jp += 4 * m
            ip += 4
            j += 4
        end
        while j < r
            out[jp] = inp[ip]
            ip += 1
            jp += m
            j += 1
        end
    end
    return
end

function unshuffle(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, r::Int, m::Int)
    if b - a < 16
        unshuffle_leaf(a, b, inp, in0, out, out0, r, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" unshuffle(a, ab, inp, in0, out, out0, r, m)
        @pragma "omp task untied" unshuffle(ab, b, inp, in0, out, out0, r, m)
        @pragma "omp taskwait"
    end
    return
end

function unshuffle_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, r::Int, m::Int)
    if b - a < 16
        unshuffle_leaf(a, b, inp, in0, out, out0, r, m)
    else
        ab = (a + b) ÷ 2
        unshuffle_seq(a, ab, inp, in0, out, out0, r, m)
        unshuffle_seq(ab, b, inp, in0, out, out0, r, m)
    end
    return
end

function fft_twiddle_gen1(inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                          W::Vector{COMPLEX}, r::Int, m::Int, nW::Int, nWdnti::Int, nWdntm::Int)
    kp = out0
    @inbounds for k in 0:r-1
        l1 = nWdnti + nWdntm * k
        r0 = i0 = 0.0
        jp = in0
        l0 = 0
        for j in 0:r-1
            rw = W[l0 + 1].re
            iw = W[l0 + 1].im
            rt = inp[jp].re
            it = inp[jp].im
            r0 += rt * rw - it * iw
            i0 += rt * iw + it * rw
            l0 += l1
            if l0 > nW
                l0 -= nW
            end
            jp += m
        end
        out[kp] = COMPLEX(r0, i0)
        kp += m
    end
    return
end

function fft_twiddle_gen(i::Int, i1::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                         W::Vector{COMPLEX}, nW::Int, nWdn::Int, r::Int, m::Int)
    if i == i1 - 1
        @pragma "omp task untied" fft_twiddle_gen1(inp, in0 + i, out, out0 + i, W, r, m, nW, nWdn * i, nWdn * m)
    else
        i2 = (i + i1) ÷ 2
        @pragma "omp task untied" fft_twiddle_gen(i, i2, inp, in0, out, out0, W, nW, nWdn, r, m)
        @pragma "omp task untied" fft_twiddle_gen(i2, i1, inp, in0, out, out0, W, nW, nWdn, r, m)
    end
    @pragma "omp taskwait"
    return
end

function fft_twiddle_gen_seq(i::Int, i1::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                             W::Vector{COMPLEX}, nW::Int, nWdn::Int, r::Int, m::Int)
    if i == i1 - 1
        fft_twiddle_gen1(inp, in0 + i, out, out0 + i, W, r, m, nW, nWdn * i, nWdn * m)
    else
        i2 = (i + i1) ÷ 2
        fft_twiddle_gen_seq(i, i2, inp, in0, out, out0, W, nW, nWdn, r, m)
        fft_twiddle_gen_seq(i2, i1, inp, in0, out, out0, W, nW, nWdn, r, m)
    end
    return
end

function fft_twiddle_2(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                       W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_2_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_twiddle_2(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp task untied" fft_twiddle_2(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_twiddle_2_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                           W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_2_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        fft_twiddle_2_seq(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        fft_twiddle_2_seq(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
    end
    return
end

function fft_unshuffle_2(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_2_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_unshuffle_2(a, ab, inp, in0, out, out0, m)
        @pragma "omp task untied" fft_unshuffle_2(ab, b, inp, in0, out, out0, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_unshuffle_2_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_2_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        fft_unshuffle_2_seq(a, ab, inp, in0, out, out0, m)
        fft_unshuffle_2_seq(ab, b, inp, in0, out, out0, m)
    end
    return
end

function fft_twiddle_4(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                       W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_4_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_twiddle_4(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp task untied" fft_twiddle_4(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_twiddle_4_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                           W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_4_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        fft_twiddle_4_seq(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        fft_twiddle_4_seq(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
    end
    return
end

function fft_unshuffle_4(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_4_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_unshuffle_4(a, ab, inp, in0, out, out0, m)
        @pragma "omp task untied" fft_unshuffle_4(ab, b, inp, in0, out, out0, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_unshuffle_4_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_4_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        fft_unshuffle_4_seq(a, ab, inp, in0, out, out0, m)
        fft_unshuffle_4_seq(ab, b, inp, in0, out, out0, m)
    end
    return
end

function fft_twiddle_8(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                       W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_8_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_twiddle_8(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp task untied" fft_twiddle_8(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_twiddle_8_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                           W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_8_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        fft_twiddle_8_seq(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        fft_twiddle_8_seq(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
    end
    return
end

function fft_unshuffle_8(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_8_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_unshuffle_8(a, ab, inp, in0, out, out0, m)
        @pragma "omp task untied" fft_unshuffle_8(ab, b, inp, in0, out, out0, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_unshuffle_8_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_8_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        fft_unshuffle_8_seq(a, ab, inp, in0, out, out0, m)
        fft_unshuffle_8_seq(ab, b, inp, in0, out, out0, m)
    end
    return
end

function fft_twiddle_16(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                        W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_16_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_twiddle_16(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp task untied" fft_twiddle_16(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_twiddle_16_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                            W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_16_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        fft_twiddle_16_seq(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        fft_twiddle_16_seq(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
    end
    return
end

function fft_unshuffle_16(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_16_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_unshuffle_16(a, ab, inp, in0, out, out0, m)
        @pragma "omp task untied" fft_unshuffle_16(ab, b, inp, in0, out, out0, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_unshuffle_16_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_16_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        fft_unshuffle_16_seq(a, ab, inp, in0, out, out0, m)
        fft_unshuffle_16_seq(ab, b, inp, in0, out, out0, m)
    end
    return
end

function fft_twiddle_32(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                        W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_32_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_twiddle_32(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp task untied" fft_twiddle_32(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_twiddle_32_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                            W::Vector{COMPLEX}, nW::Int, nWdn::Int, m::Int)
    if (b - a) < 128
        fft_twiddle_32_leaf(a, b, inp, in0, out, out0, W, nWdn, m)
    else
        ab = (a + b) ÷ 2
        fft_twiddle_32_seq(a, ab, inp, in0, out, out0, W, nW, nWdn, m)
        fft_twiddle_32_seq(ab, b, inp, in0, out, out0, W, nW, nWdn, m)
    end
    return
end

function fft_unshuffle_32(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_32_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        @pragma "omp task untied" fft_unshuffle_32(a, ab, inp, in0, out, out0, m)
        @pragma "omp task untied" fft_unshuffle_32(ab, b, inp, in0, out, out0, m)
        @pragma "omp taskwait"
    end
    return
end

function fft_unshuffle_32_seq(a::Int, b::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int, m::Int)
    if (b - a) < 128
        fft_unshuffle_32_leaf(a, b, inp, in0, out, out0, m)
    else
        ab = (a + b) ÷ 2
        fft_unshuffle_32_seq(a, ab, inp, in0, out, out0, m)
        fft_unshuffle_32_seq(ab, b, inp, in0, out, out0, m)
    end
    return
end

# `factors[f]` is C's `*factors`.
function fft_aux(n::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                 factors::Vector{Int}, f::Int, W::Vector{COMPLEX}, nW::Int)
    if n == 32
        fft_base_32(inp, in0, out, out0)
        return
    end
    if n == 16
        fft_base_16(inp, in0, out, out0)
        return
    end
    if n == 8
        fft_base_8(inp, in0, out, out0)
        return
    end
    if n == 4
        fft_base_4(inp, in0, out, out0)
        return
    end
    if n == 2
        fft_base_2(inp, in0, out, out0)
        return
    end

    r = factors[f]
    m = n ÷ r

    if r < n
        if r == 32
            @pragma "omp task untied" fft_unshuffle_32(0, m, inp, in0, out, out0, m)
        elseif r == 16
            @pragma "omp task untied" fft_unshuffle_16(0, m, inp, in0, out, out0, m)
        elseif r == 8
            @pragma "omp task untied" fft_unshuffle_8(0, m, inp, in0, out, out0, m)
        elseif r == 4
            @pragma "omp task untied" fft_unshuffle_4(0, m, inp, in0, out, out0, m)
        elseif r == 2
            @pragma "omp task untied" fft_unshuffle_2(0, m, inp, in0, out, out0, m)
        else
            unshuffle(0, m, inp, in0, out, out0, r, m)
        end

        @pragma "omp taskwait"

        for k in 0:m:n-1
            @pragma "omp task untied" fft_aux(m, out, out0 + k, inp, in0 + k, factors, f + 1, W, nW)
        end
        @pragma "omp taskwait"
    end

    if r == 2
        @pragma "omp task untied" fft_twiddle_2(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 4
        @pragma "omp task untied" fft_twiddle_4(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 8
        @pragma "omp task untied" fft_twiddle_8(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 16
        @pragma "omp task untied" fft_twiddle_16(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 32
        @pragma "omp task untied" fft_twiddle_32(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    else
        @pragma "omp task untied" fft_twiddle_gen(0, m, inp, in0, out, out0, W, nW, nW ÷ n, r, m)
    end

    @pragma "omp taskwait"

    return
end

function fft_aux_seq(n::Int, inp::Vector{COMPLEX}, in0::Int, out::Vector{COMPLEX}, out0::Int,
                     factors::Vector{Int}, f::Int, W::Vector{COMPLEX}, nW::Int)
    if n == 32
        fft_base_32(inp, in0, out, out0)
        return
    end
    if n == 16
        fft_base_16(inp, in0, out, out0)
        return
    end
    if n == 8
        fft_base_8(inp, in0, out, out0)
        return
    end
    if n == 4
        fft_base_4(inp, in0, out, out0)
        return
    end
    if n == 2
        fft_base_2(inp, in0, out, out0)
        return
    end

    r = factors[f]
    m = n ÷ r

    if r < n
        if r == 32
            fft_unshuffle_32_seq(0, m, inp, in0, out, out0, m)
        elseif r == 16
            fft_unshuffle_16_seq(0, m, inp, in0, out, out0, m)
        elseif r == 8
            fft_unshuffle_8_seq(0, m, inp, in0, out, out0, m)
        elseif r == 4
            fft_unshuffle_4_seq(0, m, inp, in0, out, out0, m)
        elseif r == 2
            fft_unshuffle_2_seq(0, m, inp, in0, out, out0, m)
        else
            unshuffle_seq(0, m, inp, in0, out, out0, r, m)
        end

        for k in 0:m:n-1
            fft_aux_seq(m, out, out0 + k, inp, in0 + k, factors, f + 1, W, nW)
        end
    end

    if r == 2
        fft_twiddle_2_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 4
        fft_twiddle_4_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 8
        fft_twiddle_8_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 16
        fft_twiddle_16_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    elseif r == 32
        fft_twiddle_32_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, m)
    else
        fft_twiddle_gen_seq(0, m, inp, in0, out, out0, W, nW, nW ÷ n, r, m)
    end

    return
end

function factors_of(n::Int)
    factors = Vector{Int}(undef, 40)
    p = 1
    l = n
    while true
        r = factor(l)
        factors[p] = r
        p += 1
        l ÷= r
        l > 1 || break
    end
    return factors
end

function fft(n::Int, inp::Vector{COMPLEX}, out::Vector{COMPLEX})
    @bots_message("Computing coefficients ")
    W = Vector{COMPLEX}(undef, n + 1)
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task untied" compute_w_coefficients(n, 0, n ÷ 2, W)
        end
    end
    @bots_message(" completed!\n")

    factors = factors_of(n)

    @bots_message("Computing FFT ")
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task untied" fft_aux(n, inp, 1, out, 1, factors, 1, W, n)
        end
    end
    @bots_message(" completed!\n")
    return
end

function fft_seq(n::Int, inp::Vector{COMPLEX}, out::Vector{COMPLEX})
    W = Vector{COMPLEX}(undef, n + 1)
    compute_w_coefficients_seq(n, 0, n ÷ 2, W)
    factors = factors_of(n)
    fft_aux_seq(n, inp, 1, out, 1, factors, 1, W, n)
    return
end

function test_correctness(n::Int, out1::Vector{COMPLEX}, out2::Vector{COMPLEX})
    err = 0.0
    @inbounds for i in 1:n
        a = sqrt((out1[i].re - out2[i].re) * (out1[i].re - out2[i].re) +
                 (out1[i].im - out2[i].im) * (out1[i].im - out2[i].im))
        d = sqrt(out2[i].re * out2[i].re + out2[i].im * out2[i].im)
        if d < -1.0e-10 || d > 1.0e-10
            a /= d
        end
        if a > err
            err = a
        end
    end
    @bots_message("relative error=%e\n", err)
    return err > 1e-3 ? BOTS_RESULT_UNSUCCESSFUL : BOTS_RESULT_SUCCESSFUL
end

function main(args::Vector{String})
    local inp::Vector{COMPLEX}, out1::Vector{COMPLEX}, out2::Vector{COMPLEX}
    bots_main(args; name = "FFT",
        parameters = () -> "Size=$bots_arg_size",
        arg_size = (32 * 1024 * 1024, "Matrix Size"),
        app_init = () -> (inp = Vector{COMPLEX}(undef, bots_arg_size); nothing),
        kernel_init = () -> (out1 = Vector{COMPLEX}(undef, bots_arg_size); fill!(inp, COMPLEX(1.0, 1.0)); nothing),
        kernel = () -> fft(bots_arg_size, inp, out1),
        seq_init = () -> (out2 = Vector{COMPLEX}(undef, bots_arg_size); fill!(inp, COMPLEX(1.0, 1.0)); nothing),
        kernel_seq = () -> fft_seq(bots_arg_size, inp, out2),
        check_uses_seq_result = true,
        check = () -> test_correctness(bots_arg_size, out1, out2))
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
