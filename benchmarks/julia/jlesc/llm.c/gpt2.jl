# jlesc llm.c: port of jlesc/openmp/llm.c/train_gpt2.c (MIT)
# The model, USE_TARGET=1 path: the part of train_gpt2.c that test_gpt2.c also compiles.
include(joinpath(@__DIR__, "..", "common", "tasking.jl"))
include(joinpath(@__DIR__, "llmc", "utils.jl"))
include(joinpath(@__DIR__, "llmc", "rand.jl"))
include(joinpath(@__DIR__, "llmc", "tokenizer.jl"))
include(joinpath(@__DIR__, "llmc", "dataloader.jl"))
using Printf

envint(name, default) = parse(Int, get(ENV, name, string(default)))
const SEQUENCE_SIZE = envint("SEQUENCE_SIZE", 64)
const BATCH_SIZE = envint("BATCH_SIZE", 4)
"Tile size along the token dimension (1 on the device: one GPU thread per token)."
const GRAN_TMP = envint("GRAN_TMP", 1)
const MT_SUBSIZE = 8

"Directory of the model, tokenizer and dev/data files (the C binary's working directory)."
const LLMC_DIR = get(ENV, "LLMC_DIR", normpath(joinpath(@__DIR__, "..", "..", "..", "c++", "jlesc", "openmp", "llm.c")))
llmc_path(file::AbstractString) = joinpath(LLMC_DIR, file)

# Buffers are flat Vector{Float32}s as in the C; a C tensor pointer is a 0-based offset into
# its buffer, so C `p[i]` is `buf[p + i + 1]`.

struct SliceHandler
    b_start::Int
    b_end::Int
    t_start::Int
    t_end::Int
    dims_starts::NTuple{2,Int}
    dims_stops::NTuple{2,Int}
end

"The (b, t) token tile passed to most kernels."
slice_bt(b, t) = SliceHandler(b, b + 1, t, t + GRAN_TMP, (0, 0), (1, GRAN_TMP))

# ----------------------------------------------------------------------------
# all the individual layers' forward and backward passes
# B = batch_size, T = sequence_length, C = channels, V = vocab_size

function encoder_forward(out, out_o, inp, wte, wte_o, wpe, wpe_o, B, T, C, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        out_bt = out_o + b * T * C + t * C
        ix = inp[b*T+t+1]
        wte_ix = wte_o + ix * C
        wpe_t = wpe_o + t * C
        for i in 1:C
            out[out_bt+i] = wte[wte_ix+i] + wpe[wpe_t+i]
        end
    end
end

function encoder_backward(dwte, dwte_o, dwpe, dwpe_o, dout, dout_o, inp, B, T, C, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        dout_bt = dout_o + b * T * C + t * C
        ix = inp[b*T+t+1]
        dwte_ix = dwte_o + ix * C
        dwpe_t = dwpe_o + t * C
        for i in 1:C
            d = dout[dout_bt+i]
            @pragma "omp atomic" dwte[dwte_ix+i] += d
            @pragma "omp atomic" dwpe[dwpe_t+i] += d
        end
    end
end

function layernorm_forward(out, out_o, mean, mean_o, rstd, rstd_o, inp, inp_o, weight, weight_o,
                           bias, bias_o, B, T, C, slh::SliceHandler)
    eps = 1.0f-5
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        x = inp_o + b * T * C + t * C
        m = 0.0f0
        for i in 1:C
            m += inp[x+i]
        end
        m = m / C
        v = 0.0f0
        for i in 1:C
            xshift = inp[x+i] - m
            v += xshift * xshift
        end
        v = v / C
        s = 1.0f0 / sqrt(v + eps)
        out_bt = out_o + b * T * C + t * C
        for i in 1:C
            n = s * (inp[x+i] - m)
            o = n * weight[weight_o+i] + bias[bias_o+i]
            out[out_bt+i] = o
        end
        mean[mean_o+b*T+t+1] = m
        rstd[rstd_o+b*T+t+1] = s
    end
end

function layernorm_backward(dinp, dinp_o, dweight, dweight_o, dbias, dbias_o, dout, dout_o, inp, inp_o,
                            weight, weight_o, mean, mean_o, rstd, rstd_o, B, T, C, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        dout_bt = dout_o + b * T * C + t * C
        inp_bt = inp_o + b * T * C + t * C
        dinp_bt = dinp_o + b * T * C + t * C
        mean_bt = mean[mean_o+b*T+t+1]
        rstd_bt = rstd[rstd_o+b*T+t+1]

        dnorm_mean = 0.0f0
        dnorm_norm_mean = 0.0f0
        for i in 1:C
            norm_bti = (inp[inp_bt+i] - mean_bt) * rstd_bt
            dnorm_i = weight[weight_o+i] * dout[dout_bt+i]
            dnorm_mean += dnorm_i
            dnorm_norm_mean += dnorm_i * norm_bti
        end
        dnorm_mean = dnorm_mean / C
        dnorm_norm_mean = dnorm_norm_mean / C

        for i in 1:C
            norm_bti = (inp[inp_bt+i] - mean_bt) * rstd_bt
            dnorm_i = weight[weight_o+i] * dout[dout_bt+i]
            @pragma "omp atomic" dbias[dbias_o+i] += dout[dout_bt+i]
            @pragma "omp atomic" dweight[dweight_o+i] += norm_bti * dout[dout_bt+i]
            dval = 0.0f0
            dval += dnorm_i
            dval -= dnorm_mean
            dval -= norm_bti * dnorm_norm_mean
            dval *= rstd_bt
            dinp[dinp_bt+i] += dval
        end
    end
end

function matmul_forward_naive(out, out_o, inp, inp_o, weight, weight_o, bias, bias_o, B, T, C, OC,
                              slh::SliceHandler)
    o_start = slh.dims_starts[1]
    o_end = slh.dims_stops[1]
    @inbounds for b in slh.b_start:slh.b_end-1, t in slh.t_start:slh.t_end-1
        bt = b * T + t
        for o in o_start:o_end-1
            val = bias === nothing ? 0.0f0 : bias[bias_o+o+1]
            for i in 1:C
                val += inp[inp_o+bt*C+i] * weight[weight_o+o*C+i]
            end
            out[out_o+bt*OC+o+1] = val
        end
    end
end

# on the device every thread computes one (token, output channel) tile: the naive kernel
matmul_forward(out, out_o, inp, inp_o, weight, weight_o, bias, bias_o, B, T, C, OC, slh::SliceHandler) =
    matmul_forward_naive(out, out_o, inp, inp_o, weight, weight_o, bias, bias_o, B, T, C, OC, slh)

const GELU_SCALING_FACTOR = sqrt(Float32(2.0 / pi))

function gelu_forward(out, out_o, inp, inp_o, B, T, C, slh::SliceHandler)
    t_start = slh.t_start + slh.dims_starts[1]
    t_end = slh.t_start + slh.dims_stops[1]
    @inbounds for b in slh.b_start:slh.b_end-1
        i_start = b * T * C + t_start * C
        i_end = b * T * C + t_end * C
        for i in i_start:i_end-1
            x = inp[inp_o+i+1]
            cube = 0.044715f0 * x * x * x
            out[out_o+i+1] = 0.5f0 * x * (1.0f0 + tanh(GELU_SCALING_FACTOR * (x + cube)))
        end
    end
end

function residual_forward(out, out_o, inp1, inp1_o, inp2, inp2_o, B, T, C, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    @inbounds for b in b_start:b_end-1
        i_start = b * T * C + slh.t_start * C
        i_end = b * T * C + slh.t_end * C
        for i in i_start+1:i_end
            out[out_o+i] = inp1[inp1_o+i] + inp2[inp2_o+i]
        end
    end
end

function softmax_forward(probs, probs_o, logits, logits_o, B, T, V, Vp, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        logits_bt = logits_o + b * T * Vp + t * Vp
        probs_bt = probs_o + b * T * Vp + t * Vp
        maxval = -10000.0f0
        for i in 1:V
            if logits[logits_bt+i] > maxval
                maxval = logits[logits_bt+i]
            end
        end
        sum = 0.0f0
        for i in 1:V
            probs[probs_bt+i] = exp(logits[logits_bt+i] - maxval)
            sum += probs[probs_bt+i]
        end
        for i in 1:V
            probs[probs_bt+i] /= sum
        end
        for i in V+1:Vp
            probs[probs_bt+i] = 0.0f0
        end
    end
end

function crossentropy_forward(losses, losses_o, probs, probs_o, targets, B, T, Vp, slh::SliceHandler)
    b_start = slh.b_start + slh.dims_starts[1]
    b_end = slh.b_start + slh.dims_stops[1]
    t_start = slh.t_start + slh.dims_starts[2]
    t_end = slh.t_start + slh.dims_stops[2]
    @inbounds for b in b_start:b_end-1, t in t_start:t_end-1
        probs_bt = probs_o + b * T * Vp + t * Vp
        ix = targets[b*T+t+1]
        losses[losses_o+b*T+t+1] = -log(probs[probs_bt+ix+1])
    end
end

# Device kernels: one GPU thread per (batch, head, token) / output element, no atomics.

function gpu_attention_forward(out, out_o, preatt, preatt_o, att, att_o, inp, inp_o, B, T, C, NH)
    C3 = C * 3
    hs = C ÷ NH
    scale = 1.0f0 / sqrt(Float32(hs))
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
               depend(in: inp[inp_o+1]) depend(out: out[out_o+1], preatt[preatt_o+1], att[att_o+1])""" for b in 0:B-1, h in 0:NH-1, t in 0:T-1
        @inbounds begin
            query_t = inp_o + b * T * C3 + t * C3 + h * hs
            preatt_bth = preatt_o + b * NH * T * T + h * T * T + t * T
            att_bth = att_o + b * NH * T * T + h * T * T + t * T

            maxval = -10000.0f0
            for t2 in 0:t
                key_t2 = inp_o + b * T * C3 + t2 * C3 + h * hs + C
                val = 0.0f0
                for i in 1:hs
                    val += inp[query_t+i] * inp[key_t2+i]
                end
                val *= scale
                if val > maxval
                    maxval = val
                end
                preatt[preatt_bth+t2+1] = val
            end

            expsum = 0.0f0
            for t2 in 0:t
                expv = exp(preatt[preatt_bth+t2+1] - maxval)
                expsum += expv
                att[att_bth+t2+1] = expv
            end
            expsum_inv = expsum == 0.0f0 ? 0.0f0 : 1.0f0 / expsum

            for t2 in 0:T-1
                att[att_bth+t2+1] = t2 <= t ? att[att_bth+t2+1] * expsum_inv : 0.0f0
            end

            out_bth = out_o + b * T * C + t * C + h * hs
            for i in 1:hs
                out[out_bth+i] = 0.0f0
            end
            for t2 in 0:t
                value_t2 = inp_o + b * T * C3 + t2 * C3 + h * hs + C * 2
                att_btht2 = att[att_bth+t2+1]
                for i in 1:hs
                    out[out_bth+i] += att_btht2 * inp[value_t2+i]
                end
            end
        end
    end
end

function gpu_attention_backward_Q(dinp, dinp_o, dpreatt, dpreatt_o, datt, datt_o, dout, dout_o,
                                  inp, inp_o, att, att_o, B, T, C, NH)
    C3 = C * 3
    hs = C ÷ NH
    scale = 1.0f0 / sqrt(Float32(hs))
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
               depend(in: inp[inp_o+1], att[att_o+1], dout[dout_o+1])
               depend(inout: dinp[dinp_o+1], dpreatt[dpreatt_o+1], datt[datt_o+1])""" for b in 0:B-1, h in 0:NH-1, t in 0:T-1
        @inbounds begin
            att_bth = att_o + b * NH * T * T + h * T * T + t * T
            datt_bth = datt_o + b * NH * T * T + h * T * T + t * T
            dpreatt_bth = dpreatt_o + b * NH * T * T + h * T * T + t * T
            dquery_t = dinp_o + b * T * C3 + t * C3 + h * hs
            dout_bth = dout_o + b * T * C + t * C + h * hs

            for t2 in 0:t
                value_t2 = inp_o + b * T * C3 + t2 * C3 + h * hs + C * 2
                for i in 1:hs
                    datt[datt_bth+t2+1] += inp[value_t2+i] * dout[dout_bth+i]
                end
            end
            # softmax backward in O(t): dpreatt[t3] = att[t3] * (datt[t3] - sum_t2 att[t2]*datt[t2])
            dot = 0.0f0
            for t2 in 0:t
                dot += att[att_bth+t2+1] * datt[datt_bth+t2+1]
            end
            for t3 in 0:t
                dpreatt[dpreatt_bth+t3+1] += att[att_bth+t3+1] * (datt[datt_bth+t3+1] - dot)
            end
            for t2 in 0:t
                key_t2 = inp_o + b * T * C3 + t2 * C3 + h * hs + C
                for i in 1:hs
                    dinp[dquery_t+i] += inp[key_t2+i] * dpreatt[dpreatt_bth+t2+1] * scale
                end
            end
        end
    end
end

function gpu_attention_backward_KV(dinp, dinp_o, dpreatt, dpreatt_o, dout, dout_o, inp, inp_o, att, att_o,
                                   B, T, C, NH)
    C3 = C * 3
    hs = C ÷ NH
    scale = 1.0f0 / sqrt(Float32(hs))
    # one thread per (b, h, key t2): accumulate dk/dv over all queries t >= t2
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
               depend(in: inp[inp_o+1], att[att_o+1], dout[dout_o+1], dpreatt[dpreatt_o+1])
               depend(inout: dinp[dinp_o+1])""" for b in 0:B-1, h in 0:NH-1, t2 in 0:T-1
        @inbounds begin
            dkey_t2 = dinp_o + b * T * C3 + t2 * C3 + h * hs + C
            dvalue_t2 = dinp_o + b * T * C3 + t2 * C3 + h * hs + C * 2
            for i in 1:hs
                dk = 0.0f0
                dv = 0.0f0
                for t in t2:T-1
                    att_bth = att_o + b * NH * T * T + h * T * T + t * T
                    dpreatt_bth = dpreatt_o + b * NH * T * T + h * T * T + t * T
                    query_t = inp_o + b * T * C3 + t * C3 + h * hs
                    dout_bth = dout_o + b * T * C + t * C + h * hs
                    dk += inp[query_t+i] * dpreatt[dpreatt_bth+t2+1] * scale
                    dv += att[att_bth+t2+1] * dout[dout_bth+i]
                end
                dinp[dkey_t2+i] += dk
                dinp[dvalue_t2+i] += dv
            end
        end
    end
end

"dinp += weight^T . dout: one thread per (token, input channel), reducing over the OC outputs."
function gpu_matmul_input_backward(dinp, dinp_o, dout, dout_o, weight, weight_o, B, T, Cin, OC)
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: dout[dout_o+1], weight[weight_o+1]) depend(inout: dinp[dinp_o+1])""" for bt in 0:B*T-1, i in 0:Cin-1
        s = 0.0f0
        for o in 0:OC-1
            s += @inbounds weight[weight_o+o*Cin+i+1] * dout[dout_o+bt*OC+o+1]
        end
        @inbounds dinp[dinp_o+bt*Cin+i+1] += s
    end
end

"dweight += dout^T . inp: one thread per (output, input channel); dbias (or `nothing`) += sum of dout."
function gpu_matmul_params_backward(dweight, dweight_o, dbias, dbias_o, dout, dout_o, inp, inp_o, B, T, Cin, OC)
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: dout[dout_o+1], inp[inp_o+1]) depend(inout: dweight[dweight_o+1])""" for o in 0:OC-1, i in 0:Cin-1
        s = 0.0f0
        for bt in 0:B*T-1
            s += @inbounds inp[inp_o+bt*Cin+i+1] * dout[dout_o+bt*OC+o+1]
        end
        @inbounds dweight[dweight_o+o*Cin+i+1] += s
    end

    if dbias !== nothing
        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                   depend(in: dout[dout_o+1]) depend(inout: dbias[dbias_o+1])""" for o in 0:OC-1
            s = 0.0f0
            for bt in 0:B*T-1
                s += @inbounds dout[dout_o+bt*OC+o+1]
            end
            @inbounds dbias[dbias_o+o+1] += s
        end
    end
end

function gpu_gelu_backward(dinp, dinp_o, inp, inp_o, dout, dout_o, N)
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
               depend(in: inp[inp_o+1], dout[dout_o+1]) depend(inout: dinp[dinp_o+1])""" for i in 1:N
        @inbounds begin
            x = inp[inp_o+i]
            tanh_arg = GELU_SCALING_FACTOR * (x + 0.044715f0 * x * x * x)
            tanh_out = tanh(tanh_arg)
            coshf_out = cosh(tanh_arg)
            sech_out = 1.0f0 / (coshf_out * coshf_out)
            local_grad = 0.5f0 * (1.0f0 + tanh_out) + sech_out * (1.5f0 * tanh_arg - GELU_SCALING_FACTOR * x)
            dinp[dinp_o+i] += local_grad * dout[dout_o+i]
        end
    end
end

function gpu_residual_backward(dinp1, dinp1_o, dinp2, dinp2_o, dout, dout_o, N)
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
               depend(in: dout[dout_o+1]) depend(inout: dinp1[dinp1_o+1], dinp2[dinp2_o+1])""" for i in 1:N
        @inbounds begin
            dinp1[dinp1_o+i] += dout[dout_o+i]
            dinp2[dinp2_o+i] += dout[dout_o+i]
        end
    end
end

"Backward through softmax and crossentropy: one thread per (token, vocabulary entry)."
function gpu_crossentropy_softmax_backward(dlogits, dlogits_o, dlosses, dlosses_o, probs, probs_o, targets,
                                           B, T, V, Vp)
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: dlosses[dlosses_o+1], probs[probs_o+1], targets[1])
               depend(inout: dlogits[dlogits_o+1])""" for bt in 0:B*T-1, i in 0:V-1
        @inbounds begin
            dloss = dlosses[dlosses_o+bt+1]
            ix = targets[bt+1]
            p = probs[probs_o+bt*Vp+i+1]
            indicator = i == ix ? 1.0f0 : 0.0f0
            dlogits[dlogits_o+bt*Vp+i+1] += (p - indicator) * dloss
        end
    end
end

# ----------------------------------------------------------------------------
# GPT-2 model definition

struct GPT2Config
    max_seq_len::Int
    vocab_size::Int
    padded_vocab_size::Int
    num_layers::Int
    num_heads::Int
    channels::Int
end

const NUM_PARAMETER_TENSORS = 16
"Offsets of the parameter tensors in `params_memory` (and of their gradients in `grads_memory`)."
struct ParameterTensors
    wte::Int       # (V, C)
    wpe::Int       # (maxT, C)
    ln1w::Int      # (L, C)
    ln1b::Int      # (L, C)
    qkvw::Int      # (L, 3*C, C)
    qkvb::Int      # (L, 3*C)
    attprojw::Int  # (L, C, C)
    attprojb::Int  # (L, C)
    ln2w::Int      # (L, C)
    ln2b::Int      # (L, C)
    fcw::Int       # (L, 4*C, C)
    fcb::Int       # (L, 4*C)
    fcprojw::Int   # (L, C, 4*C)
    fcprojb::Int   # (L, C)
    lnfw::Int      # (C)
    lnfb::Int      # (C)
end

function fill_in_parameter_sizes(config::GPT2Config)
    Vp = config.padded_vocab_size
    C = config.channels
    maxT = config.max_seq_len
    L = config.num_layers
    return [Vp * C, maxT * C, L * C, L * C, L * (3 * C) * C, L * (3 * C), L * C * C, L * C, L * C, L * C,
            L * (4 * C) * C, L * (4 * C), L * C * (4 * C), L * C, C, C]
end

"Allocates all the parameters at once; returns the memory and the offsets of the tensors."
function malloc_and_point_parameters(param_sizes::Vector{Int})
    params_memory = Vector{Float32}(undef, sum(param_sizes))
    return params_memory, ParameterTensors((cumsum(param_sizes) .- param_sizes)...)
end

const NUM_ACTIVATION_TENSORS = 23
struct ActivationTensors
    encoded::Int    # (B, T, C)
    ln1::Int        # (L, B, T, C)
    ln1_mean::Int   # (L, B, T)
    ln1_rstd::Int   # (L, B, T)
    qkv::Int        # (L, B, T, 3*C)
    atty::Int       # (L, B, T, C)
    preatt::Int     # (L, B, NH, T, T)
    att::Int        # (L, B, NH, T, T)
    attproj::Int    # (L, B, T, C)
    residual2::Int  # (L, B, T, C)
    ln2::Int        # (L, B, T, C)
    ln2_mean::Int   # (L, B, T)
    ln2_rstd::Int   # (L, B, T)
    fch::Int        # (L, B, T, 4*C)
    fch_gelu::Int   # (L, B, T, 4*C)
    fcproj::Int     # (L, B, T, C)
    residual3::Int  # (L, B, T, C)
    lnf::Int        # (B, T, C)
    lnf_mean::Int   # (B, T)
    lnf_rstd::Int   # (B, T)
    logits::Int     # (B, T, V)
    probs::Int      # (B, T, V)
    losses::Int     # (B, T)
end

function fill_in_activation_sizes(config::GPT2Config, B::Int, T::Int)
    Vp = config.padded_vocab_size
    L = config.num_layers
    NH = config.num_heads
    C = config.channels
    C4 = 4 * C
    return [B * T * C, L * B * T * C, L * B * T, L * B * T, L * B * T * 3 * C, L * B * T * C,
            L * B * NH * T * T, L * B * NH * T * T, L * B * T * C, L * B * T * C, L * B * T * C,
            L * B * T, L * B * T, L * B * T * C4, L * B * T * C4, L * B * T * C, L * B * T * C,
            B * T * C, B * T, B * T, B * T * Vp, B * T * Vp, B * T]
end

function malloc_and_point_activations(act_sizes::Vector{Int})
    acts_memory = Vector{Float32}(undef, sum(act_sizes))
    return acts_memory, ActivationTensors((cumsum(act_sizes) .- act_sizes)...)
end

mutable struct GPT2
    config::GPT2Config
    # the weights (parameters) of the model, and their sizes
    params::ParameterTensors
    param_sizes::Vector{Int}
    params_memory::Vector{Float32}
    num_parameters::Int
    # gradients of the weights
    grads::ParameterTensors
    grads_memory::Vector{Float32}
    # buffers for the AdamW optimizer
    m_memory::Vector{Float32}
    v_memory::Vector{Float32}
    # the activations of the model, and their sizes
    acts::ActivationTensors
    act_sizes::Vector{Int}
    acts_memory::Vector{Float32}
    num_activations::Int
    # gradients of the activations
    grads_acts::ActivationTensors
    grads_acts_memory::Vector{Float32}
    # other run state configuration (empty buffers are the C's NULL)
    batch_size::Int
    seq_len::Int
    inputs::Vector{Int32}
    targets::Vector{Int32}
    mean_loss::Vector{Float32}  # 1-element, device resident
end

function gpt2_build_from_checkpoint(checkpoint_path::AbstractString)
    model_file = @fopenCheck(checkpoint_path, "rb")
    model_header = Vector{Int32}(undef, 256)
    @freadCheck(model_header, model_file)
    if model_header[1] != 20240326
        print(stderr, "Bad magic model file\n")
        exit(1)
    end
    if model_header[2] != 3
        print(stderr, "Bad version in model file\n")
        print(stderr, "---> HINT: try to re-run `python train_gpt2.py`\n")
        exit(1)
    end

    maxT, V, L, NH, C, Vp = Int.(model_header[3:8])
    config = GPT2Config(maxT, V, Vp, L, NH, C)
    print(stderr, "[GPT-2]\n")
    @printf(stderr, "max_seq_len: %d\n", maxT)
    @printf(stderr, "vocab_size: %d\n", V)
    @printf(stderr, "padded_vocab_size: %d\n", Vp)
    @printf(stderr, "num_layers: %d\n", L)
    @printf(stderr, "num_heads: %d\n", NH)
    @printf(stderr, "channels: %d\n", C)

    param_sizes = fill_in_parameter_sizes(config)
    num_parameters = sum(param_sizes)
    @printf(stderr, "num_parameters: %d\n", num_parameters)

    params_memory, params = malloc_and_point_parameters(param_sizes)
    @freadCheck(params_memory, model_file)
    @fcloseCheck(model_file)

    none = ActivationTensors(ntuple(_ -> 0, NUM_ACTIVATION_TENSORS)...)
    return GPT2(config, params, param_sizes, params_memory, num_parameters, params, Float32[], Float32[],
                Float32[], none, zeros(Int, NUM_ACTIVATION_TENSORS), Float32[], 0, none, Float32[], 0, 0,
                Int32[], Int32[], Float32[-1.0f0])
end

function gpt2_estimate_mfu(model::GPT2, num_tokens::Int, dt::Real, num_cpus::Integer)::Float32
    N = model.num_parameters
    L = model.config.num_layers
    C = model.config.channels
    T = model.seq_len
    flops_per_token = 6 * N + 6 * L * C * T
    flops_per_step = flops_per_token * num_tokens
    flops_achieved = Float32(flops_per_step) * (1.0f0 / Float32(dt))
    double_precision = 2
    MN5_cpus_per_node = 112
    MN5_num_procs_per_node = 2
    intel_xeon_platinium_8480_plus_gflops = 2329.6f0
    flops_promised = (Float32(num_cpus) / MN5_cpus_per_node) * double_precision * MN5_num_procs_per_node *
                     intel_xeon_platinium_8480_plus_gflops * 1.0f9
    flops_promised < 0 && return -1.0f0
    return flops_achieved / flops_promised
end

function allocate_activations(model::GPT2, B::Int, T::Int)
    model.batch_size = B
    model.seq_len = T
    model.act_sizes = fill_in_activation_sizes(model.config, B, T)
    model.num_activations = sum(model.act_sizes)
    model.acts_memory, model.acts = malloc_and_point_activations(model.act_sizes)
    model.inputs = Vector{Int32}(undef, B * T)
    model.targets = Vector{Int32}(undef, B * T)
    return nothing
end

"Eagerly allocates every model buffer for (B, T), to map them onto the device before the loop."
function gpt2_allocate(model::GPT2, B::Int, T::Int)
    isempty(model.acts_memory) && allocate_activations(model, B, T)
    if isempty(model.grads_memory)
        model.grads_memory, model.grads = malloc_and_point_parameters(model.param_sizes)
        model.grads_acts_memory, model.grads_acts = malloc_and_point_activations(model.act_sizes)
    end
    if isempty(model.m_memory)
        model.m_memory = zeros(Float32, model.num_parameters)
        model.v_memory = zeros(Float32, model.num_parameters)
    end
    return nothing
end

"Forward pass on device-resident buffers; `targets` may be empty (the C's NULL)."
function gpt2_forward(model::GPT2, inputs::Vector{Int32}, targets::Vector{Int32}, B::Int, T::Int)
    if isempty(model.params_memory)
        print(stderr, "Error: model was not initialized properly.\n")
        exit(1)
    end

    V = model.config.vocab_size
    Vp = model.config.padded_vocab_size
    L = model.config.num_layers
    NH = model.config.num_heads
    C = model.config.channels
    C3 = 3 * C
    C4 = 4 * C

    # allocate space for all the activations if needed (done here, lazily)
    if isempty(model.acts_memory)
        allocate_activations(model, B, T)
        @printf(stderr, "num_activations: %d\n\n\n", model.num_activations)
    elseif B != model.batch_size || T != model.seq_len
        @printf(stderr, "Model: B=%d T=%d, Desired: B=%d T=%d\n", model.batch_size, model.seq_len, B, T)
        exit(1)
    end

    params = model.params
    acts = model.acts
    params_memory = model.params_memory
    acts_memory = model.acts_memory
    fwd_inputs = model.inputs
    fwd_targets = model.targets
    mean_loss = model.mean_loss
    acts_lnf = acts.lnf
    acts_lnf_mean = acts.lnf_mean
    acts_lnf_rstd = acts.lnf_rstd
    acts_losses = acts.losses
    acts_probs = acts.probs
    acts_logits = acts.logits
    acts_encoded = acts.encoded
    params_lnfw = params.lnfw
    params_lnfb = params.lnfb
    params_wte = params.wte
    params_wpe = params.wpe

    # host-side validation and cache of the freshly loaded tokens, then their H2D
    @pragma """omp task replayable(USE_TASKGRAPH) depend(in: inputs[1], targets[1])
               depend(out: fwd_inputs[1], fwd_targets[1])""" begin
        for i in 1:B*T
            @assert 0 <= inputs[i] < V
            fwd_inputs[i] = inputs[i]
            if !isempty(targets)
                @assert 0 <= targets[i] < V
                fwd_targets[i] = targets[i]
            end
        end
    end
    @pragma "omp target update to(fwd_inputs, fwd_targets) nowait replayable(USE_TASKGRAPH) depend(inout: fwd_inputs[1], fwd_targets[1])"

    # forward pass
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: fwd_inputs[1], params_memory[params_wte+1], params_memory[params_wpe+1])
               depend(out: acts_memory[acts_encoded+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        encoder_forward(acts_memory, acts_encoded, fwd_inputs, params_memory, params_wte, params_memory, params_wpe,
                        B, T, C, slice_bt(b, t))
    end

    for l in 0:L-1
        local residual = l == 0 ? acts.encoded : acts.residual3 + (l - 1) * B * T * C

        # get the pointers of the weights for this layer
        l_ln1w = params.ln1w + l * C
        l_ln1b = params.ln1b + l * C
        l_qkvw = params.qkvw + l * 3 * C * C
        l_qkvb = params.qkvb + l * 3 * C
        l_attprojw = params.attprojw + l * C * C
        l_attprojb = params.attprojb + l * C
        l_ln2w = params.ln2w + l * C
        l_ln2b = params.ln2b + l * C
        l_fcw = params.fcw + l * C4 * C
        l_fcb = params.fcb + l * C4
        l_fcprojw = params.fcprojw + l * C * C4
        l_fcprojb = params.fcprojb + l * C

        # get the pointers of the activations for this layer
        l_ln1 = acts.ln1 + l * B * T * C
        l_ln1_mean = acts.ln1_mean + l * B * T
        l_ln1_rstd = acts.ln1_rstd + l * B * T
        l_qkv = acts.qkv + l * B * T * 3 * C
        l_atty = acts.atty + l * B * T * C
        l_preatt = acts.preatt + l * B * NH * T * T
        l_att = acts.att + l * B * NH * T * T
        l_attproj = acts.attproj + l * B * T * C
        l_residual2 = acts.residual2 + l * B * T * C
        l_ln2 = acts.ln2 + l * B * T * C
        l_ln2_mean = acts.ln2_mean + l * B * T
        l_ln2_rstd = acts.ln2_rstd + l * B * T
        l_fch = acts.fch + l * B * T * C4
        l_fch_gelu = acts.fch_gelu + l * B * T * C4
        l_fcproj = acts.fcproj + l * B * T * C
        l_residual3 = acts.residual3 + l * B * T * C

        # now do the forward pass
        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[residual+1], params_memory[l_ln1w+1], params_memory[l_ln1b+1])
                   depend(out: acts_memory[l_ln1+1], acts_memory[l_ln1_mean+1], acts_memory[l_ln1_rstd+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            layernorm_forward(acts_memory, l_ln1, acts_memory, l_ln1_mean, acts_memory, l_ln1_rstd, acts_memory, residual,
                              params_memory, l_ln1w, params_memory, l_ln1b, B, T, C, slice_bt(b, t))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
                   depend(in: acts_memory[l_ln1+1], params_memory[l_qkvw+1], params_memory[l_qkvb+1])
                   depend(out: acts_memory[l_qkv+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1, o in 0:C3-1
            matmul_forward(acts_memory, l_qkv, acts_memory, l_ln1, params_memory, l_qkvw, params_memory, l_qkvb,
                           B, T, C, C3, SliceHandler(b, b + 1, t, t + GRAN_TMP, (o, 0), (o + 1, GRAN_TMP)))
        end

        gpu_attention_forward(acts_memory, l_atty, acts_memory, l_preatt, acts_memory, l_att, acts_memory, l_qkv,
                              B, T, C, NH)

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
                   depend(in: acts_memory[l_atty+1], params_memory[l_attprojw+1], params_memory[l_attprojb+1])
                   depend(out: acts_memory[l_attproj+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1, o in 0:C-1
            matmul_forward(acts_memory, l_attproj, acts_memory, l_atty, params_memory, l_attprojw, params_memory,
                           l_attprojb, B, T, C, C, SliceHandler(b, b + 1, t, t + GRAN_TMP, (o, 0), (o + 1, GRAN_TMP)))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[l_attproj+1], acts_memory[residual+1])
                   depend(out: acts_memory[l_residual2+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            residual_forward(acts_memory, l_residual2, acts_memory, residual, acts_memory, l_attproj, B, T, C,
                             slice_bt(b, t))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[l_residual2+1], params_memory[l_ln2w+1], params_memory[l_ln2b+1])
                   depend(out: acts_memory[l_ln2+1], acts_memory[l_ln2_mean+1], acts_memory[l_ln2_rstd+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            layernorm_forward(acts_memory, l_ln2, acts_memory, l_ln2_mean, acts_memory, l_ln2_rstd, acts_memory,
                              l_residual2, params_memory, l_ln2w, params_memory, l_ln2b, B, T, C, slice_bt(b, t))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
                   depend(in: acts_memory[l_ln2+1], params_memory[l_fcw+1], params_memory[l_fcb+1])
                   depend(out: acts_memory[l_fch+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1, o in 0:C4-1
            matmul_forward(acts_memory, l_fch, acts_memory, l_ln2, params_memory, l_fcw, params_memory, l_fcb,
                           B, T, C, C4, SliceHandler(b, b + 1, t, t + GRAN_TMP, (o, 0), (o + 1, GRAN_TMP)))
        end

        # gelu_forward reads the token range from dims[0]
        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[l_fch+1]) depend(out: acts_memory[l_fch_gelu+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            gelu_forward(acts_memory, l_fch_gelu, acts_memory, l_fch, B, T, C4,
                         SliceHandler(b, b + 1, t, t + GRAN_TMP, (0, 0), (GRAN_TMP, 0)))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
                   depend(in: acts_memory[l_fch_gelu+1], params_memory[l_fcprojw+1], params_memory[l_fcprojb+1])
                   depend(out: acts_memory[l_fcproj+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1, o in 0:C-1
            matmul_forward(acts_memory, l_fcproj, acts_memory, l_fch_gelu, params_memory, l_fcprojw, params_memory,
                           l_fcprojb, B, T, C4, C, SliceHandler(b, b + 1, t, t + GRAN_TMP, (o, 0), (o + 1, GRAN_TMP)))
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[l_fcproj+1], acts_memory[l_residual2+1])
                   depend(out: acts_memory[l_residual3+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            residual_forward(acts_memory, l_residual3, acts_memory, l_residual2, acts_memory, l_fcproj, B, T, C,
                             slice_bt(b, t))
        end
    end

    residual = acts.residual3 + (L - 1) * B * T * C  # last residual is in residual3

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: acts_memory[residual+1], params_memory[params_lnfw+1], params_memory[params_lnfb+1])
               depend(out: acts_memory[acts_lnf+1], acts_memory[acts_lnf_mean+1], acts_memory[acts_lnf_rstd+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        layernorm_forward(acts_memory, acts_lnf, acts_memory, acts_lnf_mean, acts_memory, acts_lnf_rstd, acts_memory,
                          residual, params_memory, params_lnfw, params_memory, params_lnfb, B, T, C, slice_bt(b, t))
    end

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(3)
               depend(in: acts_memory[acts_lnf+1], params_memory[params_wte+1])
               depend(out: acts_memory[acts_logits+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1, o in 0:Vp-1
        matmul_forward(acts_memory, acts_logits, acts_memory, acts_lnf, params_memory, params_wte, nothing, 0,
                       B, T, C, Vp, SliceHandler(b, b + 1, t, t + GRAN_TMP, (o, 0), (o + 1, GRAN_TMP)))
    end

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: acts_memory[acts_logits+1]) depend(out: acts_memory[acts_probs+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        softmax_forward(acts_memory, acts_probs, acts_memory, acts_logits, B, T, V, Vp, slice_bt(b, t))
    end

    # also forward the cross-entropy loss function if we have the targets
    if !isempty(targets)
        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[acts_probs+1], fwd_targets[1]) depend(out: acts_memory[acts_losses+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            crossentropy_forward(acts_memory, acts_losses, acts_memory, acts_probs, fwd_targets, B, T, Vp,
                                 slice_bt(b, t))
        end

        @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(out: mean_loss[1])" begin
            @inbounds mean_loss[1] = 0.0f0
        end

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: acts_memory[acts_losses+1]) depend(inout: mean_loss[1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            l = 0.0f0
            for g in 0:GRAN_TMP-1
                l += @inbounds acts_memory[acts_losses+b*T+t+g+1]
            end
            @pragma "omp atomic" mean_loss[1] += l
        end

        @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(inout: mean_loss[1]) firstprivate(B, T)" begin
            @inbounds mean_loss[1] = mean_loss[1] / (B * T)
        end
    else
        # if we don't have targets, we don't have a loss
        mean_loss[1] = -1.0f0
    end
end

"Zeroes `memory` with one device kernel per (tensor, layer) slice, the base the consumers depend on."
function zero_slices(memory::Vector{Float32}, sizes::Vector{Int}, partitioning)
    memory_ptr = 0
    for i in eachindex(sizes)
        memory_size = sizes[i] ÷ partitioning[i]
        for _ in 1:partitioning[i]
            ptr = memory_ptr
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(out: memory[ptr+1])" for j in 1:memory_size
                @inbounds memory[ptr+j] = 0.0f0
            end
            memory_ptr += memory_size
        end
    end
end

function gpt2_zero_grad(model::GPT2)
    if isempty(model.grads_memory)
        model.grads_memory, model.grads = malloc_and_point_parameters(model.param_sizes)
        model.grads_acts_memory, model.grads_acts = malloc_and_point_activations(model.act_sizes)
    end
    L = model.config.num_layers
    zero_slices(model.grads_memory, model.param_sizes, (1, 1, L, L, L, L, L, L, L, L, L, L, L, L, 1, 1))
    zero_slices(model.grads_acts_memory, model.act_sizes,
                (1, L, L, L, L, L, L, L, L, L, L, L, L, L, L, L, L, 1, 1, 1, 1, 1, 1))
end

function gpt2_backward(model::GPT2)
    B = model.batch_size
    T = model.seq_len
    V = model.config.vocab_size
    Vp = model.config.padded_vocab_size
    L = model.config.num_layers
    NH = model.config.num_heads
    C = model.config.channels
    C3 = C * 3
    C4 = C * 4

    params = model.params
    grads = model.grads
    acts = model.acts
    grads_acts = model.grads_acts
    params_memory = model.params_memory
    grads_memory = model.grads_memory
    acts_memory = model.acts_memory
    grads_acts_memory = model.grads_acts_memory
    grads_acts_logits = grads_acts.logits
    grads_acts_losses = grads_acts.losses
    grads_acts_lnf = grads_acts.lnf
    grads_acts_encoded = grads_acts.encoded
    acts_probs = acts.probs
    acts_lnf = acts.lnf
    acts_lnf_mean = acts.lnf_mean
    acts_lnf_rstd = acts.lnf_rstd
    grads_wte = grads.wte
    grads_lnfw = grads.lnfw
    grads_lnfb = grads.lnfb
    grads_wpe = grads.wpe
    params_wte = params.wte
    params_lnfw = params.lnfw
    model_targets = model.targets
    model_inputs = model.inputs

    # we kick off the chain rule by filling in dlosses with 1.0f/(B*T)
    dloss_mean = 1.0f0 / (BATCH_SIZE * SEQUENCE_SIZE)

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(out: grads_acts_memory[grads_acts_losses+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        for k in 0:GRAN_TMP-1
            @inbounds grads_acts_memory[grads_acts_losses+b*T+t+k+1] = dloss_mean
        end
    end

    gpu_crossentropy_softmax_backward(grads_acts_memory, grads_acts_logits, grads_acts_memory, grads_acts_losses,
                                      acts_memory, acts_probs, model_targets, B, T, V, Vp)
    gpu_matmul_params_backward(grads_memory, grads_wte, nothing, 0, grads_acts_memory, grads_acts_logits,
                               acts_memory, acts_lnf, B, T, C, Vp)
    gpu_matmul_input_backward(grads_acts_memory, grads_acts_lnf, grads_acts_memory, grads_acts_logits,
                              params_memory, params_wte, B, T, C, Vp)

    residual = acts.residual3 + (L - 1) * B * T * C         # last layer's residual
    dresidual = grads_acts.residual3 + (L - 1) * B * T * C  # write to last layer's residual

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: grads_acts_memory[grads_acts_lnf+1], acts_memory[residual+1], params_memory[params_lnfw+1],
                          acts_memory[acts_lnf_mean+1], acts_memory[acts_lnf_rstd+1])
               depend(inout: grads_acts_memory[dresidual+1], grads_memory[grads_lnfw+1], grads_memory[grads_lnfb+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        layernorm_backward(grads_acts_memory, dresidual, grads_memory, grads_lnfw, grads_memory, grads_lnfb,
                           grads_acts_memory, grads_acts_lnf, acts_memory, residual, params_memory, params_lnfw,
                           acts_memory, acts_lnf_mean, acts_memory, acts_lnf_rstd, B, T, C, slice_bt(b, t))
    end

    for l in L-1:-1:0
        local residual = l == 0 ? acts.encoded : acts.residual3 + (l - 1) * B * T * C
        local dresidual = l == 0 ? grads_acts.encoded : grads_acts.residual3 + (l - 1) * B * T * C

        # get the pointers of the weights for this layer
        l_ln1w = params.ln1w + l * C
        l_qkvw = params.qkvw + l * C3 * C
        l_attprojw = params.attprojw + l * C * C
        l_ln2w = params.ln2w + l * C
        l_fcw = params.fcw + l * C4 * C
        l_fcprojw = params.fcprojw + l * C * C4
        # get the pointers of the gradients of the weights for this layer
        dl_ln1w = grads.ln1w + l * C
        dl_ln1b = grads.ln1b + l * C
        dl_qkvw = grads.qkvw + l * C3 * C
        dl_qkvb = grads.qkvb + l * C3
        dl_attprojw = grads.attprojw + l * C * C
        dl_attprojb = grads.attprojb + l * C
        dl_ln2w = grads.ln2w + l * C
        dl_ln2b = grads.ln2b + l * C
        dl_fcw = grads.fcw + l * C4 * C
        dl_fcb = grads.fcb + l * C4
        dl_fcprojw = grads.fcprojw + l * C * C4
        dl_fcprojb = grads.fcprojb + l * C
        # get the pointers of the activations for this layer
        l_ln1 = acts.ln1 + l * B * T * C
        l_ln1_mean = acts.ln1_mean + l * B * T
        l_ln1_rstd = acts.ln1_rstd + l * B * T
        l_qkv = acts.qkv + l * B * T * C3
        l_atty = acts.atty + l * B * T * C
        l_att = acts.att + l * B * NH * T * T
        l_residual2 = acts.residual2 + l * B * T * C
        l_ln2 = acts.ln2 + l * B * T * C
        l_ln2_mean = acts.ln2_mean + l * B * T
        l_ln2_rstd = acts.ln2_rstd + l * B * T
        l_fch = acts.fch + l * B * T * C4
        l_fch_gelu = acts.fch_gelu + l * B * T * C4
        # get the pointers of the gradients of the activations for this layer
        dl_ln1 = grads_acts.ln1 + l * B * T * C
        dl_qkv = grads_acts.qkv + l * B * T * C3
        dl_atty = grads_acts.atty + l * B * T * C
        dl_preatt = grads_acts.preatt + l * B * NH * T * T
        dl_att = grads_acts.att + l * B * NH * T * T
        dl_attproj = grads_acts.attproj + l * B * T * C
        dl_residual2 = grads_acts.residual2 + l * B * T * C
        dl_ln2 = grads_acts.ln2 + l * B * T * C
        dl_fch = grads_acts.fch + l * B * T * C4
        dl_fch_gelu = grads_acts.fch_gelu + l * B * T * C4
        dl_fcproj = grads_acts.fcproj + l * B * T * C
        dl_residual3 = grads_acts.residual3 + l * B * T * C

        # backprop this layer
        gpu_residual_backward(grads_acts_memory, dl_residual2, grads_acts_memory, dl_fcproj, grads_acts_memory,
                              dl_residual3, B * T * C)
        gpu_matmul_params_backward(grads_memory, dl_fcprojw, grads_memory, dl_fcprojb, grads_acts_memory, dl_fcproj,
                                   acts_memory, l_fch_gelu, B, T, C4, C)
        gpu_matmul_input_backward(grads_acts_memory, dl_fch_gelu, grads_acts_memory, dl_fcproj, params_memory,
                                  l_fcprojw, B, T, C4, C)
        gpu_gelu_backward(grads_acts_memory, dl_fch, acts_memory, l_fch, grads_acts_memory, dl_fch_gelu, B * T * C4)
        gpu_matmul_params_backward(grads_memory, dl_fcw, grads_memory, dl_fcb, grads_acts_memory, dl_fch,
                                   acts_memory, l_ln2, B, T, C, C4)
        gpu_matmul_input_backward(grads_acts_memory, dl_ln2, grads_acts_memory, dl_fch, params_memory, l_fcw,
                                  B, T, C, C4)

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: grads_acts_memory[dl_ln2+1], acts_memory[l_residual2+1], params_memory[l_ln2w+1],
                              acts_memory[l_ln2_mean+1], acts_memory[l_ln2_rstd+1])
                   depend(inout: grads_acts_memory[dl_residual2+1], grads_memory[dl_ln2w+1], grads_memory[dl_ln2b+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            layernorm_backward(grads_acts_memory, dl_residual2, grads_memory, dl_ln2w, grads_memory, dl_ln2b,
                               grads_acts_memory, dl_ln2, acts_memory, l_residual2, params_memory, l_ln2w,
                               acts_memory, l_ln2_mean, acts_memory, l_ln2_rstd, B, T, C, slice_bt(b, t))
        end

        gpu_residual_backward(grads_acts_memory, dresidual, grads_acts_memory, dl_attproj, grads_acts_memory,
                              dl_residual2, B * T * C)
        gpu_matmul_params_backward(grads_memory, dl_attprojw, grads_memory, dl_attprojb, grads_acts_memory,
                                   dl_attproj, acts_memory, l_atty, B, T, C, C)
        gpu_matmul_input_backward(grads_acts_memory, dl_atty, grads_acts_memory, dl_attproj, params_memory,
                                  l_attprojw, B, T, C, C)
        gpu_attention_backward_Q(grads_acts_memory, dl_qkv, grads_acts_memory, dl_preatt, grads_acts_memory, dl_att,
                                 grads_acts_memory, dl_atty, acts_memory, l_qkv, acts_memory, l_att, B, T, C, NH)
        gpu_attention_backward_KV(grads_acts_memory, dl_qkv, grads_acts_memory, dl_preatt, grads_acts_memory, dl_atty,
                                  acts_memory, l_qkv, acts_memory, l_att, B, T, C, NH)
        gpu_matmul_params_backward(grads_memory, dl_qkvw, grads_memory, dl_qkvb, grads_acts_memory, dl_qkv,
                                   acts_memory, l_ln1, B, T, C, C3)
        gpu_matmul_input_backward(grads_acts_memory, dl_ln1, grads_acts_memory, dl_qkv, params_memory, l_qkvw,
                                  B, T, C, C3)

        @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
                   depend(in: grads_acts_memory[dl_ln1+1], acts_memory[residual+1], params_memory[l_ln1w+1],
                              acts_memory[l_ln1_mean+1], acts_memory[l_ln1_rstd+1])
                   depend(inout: grads_acts_memory[dresidual+1], grads_memory[dl_ln1w+1], grads_memory[dl_ln1b+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
            layernorm_backward(grads_acts_memory, dresidual, grads_memory, dl_ln1w, grads_memory, dl_ln1b,
                               grads_acts_memory, dl_ln1, acts_memory, residual, params_memory, l_ln1w,
                               acts_memory, l_ln1_mean, acts_memory, l_ln1_rstd, B, T, C, slice_bt(b, t))
        end
    end

    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait collapse(2)
               depend(in: grads_acts_memory[grads_acts_encoded+1], model_inputs[1])
               depend(inout: grads_memory[grads_wte+1], grads_memory[grads_wpe+1])""" for b in 0:B-1, t in 0:GRAN_TMP:T-1
        encoder_backward(grads_memory, grads_wte, grads_memory, grads_wpe, grads_acts_memory, grads_acts_encoded,
                         model_inputs, B, T, C, slice_bt(b, t))
    end
end

"AdamW update of one parameter slice: one device thread per parameter."
function gpt2_update_slice_iter(params, params_o, grads, grads_o, m_memory, m_o, v_memory, v_o, size,
                                learning_rate, beta1, beta2, eps, weight_decay, step::Vector{Int32})
    @pragma """omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
               depend(in: grads[grads_o+1], step[1])
               depend(inout: params[params_o+1], m_memory[m_o+1], v_memory[v_o+1])""" for j in 1:size
        @inbounds begin
            bias_1 = Float32(1.0 - beta1^Float32(step[1]))
            bias_2 = Float32(1.0 - beta2^Float32(step[1]))
            param = params[params_o+j]
            grad = grads[grads_o+j]
            m = beta1 * m_memory[m_o+j] + (1.0f0 - beta1) * grad
            v = beta2 * v_memory[v_o+j] + (1.0f0 - beta2) * grad * grad
            m_memory[m_o+j] = m
            v_memory[v_o+j] = v
            params[params_o+j] -= learning_rate * ((m / bias_1) / (sqrt(v / bias_2) + eps) + weight_decay * param)
        end
    end
end

"AdamW over every (tensor, layer) slice, then the device-resident step counter `t[1]` += 1."
function gpt2_update(model::GPT2, learning_rate::Float32, beta1::Float32, beta2::Float32, eps::Float32,
                     weight_decay::Float32, t::Vector{Int32})
    if isempty(model.m_memory)
        model.m_memory = zeros(Float32, model.num_parameters)
        model.v_memory = zeros(Float32, model.num_parameters)
    end
    L = model.config.num_layers
    grads_partitioning = (1, 1, L, L, L, L, L, L, L, L, L, L, L, L, 1, 1)

    params_ptr = 0
    grads_ptr = 0
    offset = 0
    for i in 1:NUM_PARAMETER_TENSORS
        for _ in 1:grads_partitioning[i]
            memory_size = model.param_sizes[i] ÷ grads_partitioning[i]
            gpt2_update_slice_iter(model.params_memory, params_ptr, model.grads_memory, grads_ptr, model.m_memory,
                                   offset, model.v_memory, offset, memory_size, learning_rate, beta1, beta2, eps,
                                   weight_decay, t)
            params_ptr += memory_size
            grads_ptr += memory_size
            offset += memory_size
        end
    end

    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(inout: t[1:1], model)" begin
        @inbounds t[1] += Int32(1)
    end
end
