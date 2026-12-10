# BOTS alignment: code shared by alignment_for.jl and alignment_single.jl, port of
# bots/omp-tasks/alignment/alignment_{for,single}/{alignment.c,alignment.h,param.h,sequence.c,app-desc.h} (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :none || error("alignment has no cut-off versions: unset BOTS_CUTOFF (got $BOTS_CUTOFF)")

const MAXLINE = 512
const NUMRES = 32
const MAX_ALN_LENGTH = 5000
const INT_SCALE = 100
const dnaFlag = false
const clustalw = false

const amino_acid_order = "ABCDEFGHIKLMNPQRSTVWXYZ"
const amino_acid_codes = "ABCDEFGHIKLMNPQRSTUVWXYZ-"

const gon250mt = Cint[
    24,
    0, 0,
    5, 0, 115,
    -3, 0, -32, 47,
    0, 0, -30, 27, 36,
    -23, 0, -8, -45, -39, 70,
    5, 0, -20, 1, -8, -52, 66,
    -8, 0, -13, 4, 4, -1, -14, 60,
    -8, 0, -11, -38, -27, 10, -45, -22, 40,
    -4, 0, -28, 5, 12, -33, -11, 6, -21, 32,
    -12, 0, -15, -40, -28, 20, -44, -19, 28, -21, 40,
    -7, 0, -9, -30, -20, 16, -35, -13, 25, -14, 28, 43,
    -3, 0, -18, 22, 9, -31, 4, 12, -28, 8, -30, -22, 38,
    3, 0, -31, -7, -5, -38, -16, -11, -26, -6, -23, -24, -9, 76,
    -2, 0, -24, 9, 17, -26, -10, 12, -19, 15, -16, -10, 7, -2, 27,
    -6, 0, -22, -3, 4, -32, -10, 6, -24, 27, -22, -17, 3, -9, 15, 47,
    11, 0, 1, 5, 2, -28, 4, -2, -18, 1, -21, -14, 9, 4, 2, -2, 22,
    6, 0, -5, 0, -1, -22, -11, -3, -6, 1, -13, -6, 5, 1, 0, -2, 15, 25,
    1, 0, 0, -29, -19, 1, -33, -20, 31, -17, 18, 16, -22, -18, -15, -20, -10, 0, 34,
    -36, 0, -10, -52, -43, 36, -40, -8, -18, -35, -7, -10, -36, -50, -27, -16, -33, -35, -26, 142,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    -22, 0, -5, -28, -27, 51, -40, 22, -7, -21, 0, -2, -14, -31, -17, -18, -19, -19, -11, 41, 0, 78,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

global gap_pos1::Int = 0
global gap_pos2::Int = 0
global mat_avscore::Int = 0
global nseqs::Int = 0
global max_aa::Int = 0
global pw_go_penalty::Float64 = 0.0
global pw_ge_penalty::Float64 = 0.0
global gap_open_scale::Float64 = 0.0
global gap_extend_scale::Float64 = 0.0

const def_aa_xref = zeros(Int, NUMRES + 1)
const matrix = zeros(Cint, NUMRES * NUMRES)  # C matrix[i][j] at [i*NUMRES+j+1]
# Sequence k is seq_array[k] (k = 1:nseqs, as in C), its residues seq_array[k][1:seqlen_array[k]].
const seq_array = Vector{Int8}[]
const seqlen_array = Int[]
const names = String[]

global bench_output::Vector{Cint} = Cint[]
global seq_output::Vector{Cint} = Cint[]

# Scratch of one pairwise alignment: the C stack arrays (displ of the task, HH and DD of
# forward_pass, reverse_pass and diff, RR and SS of diff, all dead once their function has
# computed its result) and the print_ptr and last_print C passes by pointer.
mutable struct Workspace
    print_ptr::Int
    last_print::Int
    const displ::Vector{Int}
    const HH::Vector{Int}
    const DD::Vector{Int}
    const RR::Vector{Int}
    const SS::Vector{Int}
end
Workspace() = Workspace(0, 0, Vector{Int}(undef, 2MAX_ALN_LENGTH + 1),
                        (Vector{Int}(undef, MAX_ALN_LENGTH) for _ in 1:4)...)

@inline tbgap(k, tb, gh) = k <= 0 ? 0 : tb + gh * k
@inline tegap(k, te, gh) = k <= 0 ? 0 : te + gh * k

@inline function del(k::Int, w::Workspace)
    @inbounds if w.last_print < 0
        w.displ[w.print_ptr] -= k
        w.last_print = w.displ[w.print_ptr]
    else
        w.last_print = w.displ[w.print_ptr+1] = -k
        w.print_ptr += 1
    end
end

@inline function add(v::Int, w::Workspace)
    @inbounds if w.last_print < 0
        w.displ[w.print_ptr] = v
        w.displ[w.print_ptr+1] = w.last_print
        w.print_ptr += 1
    else
        w.last_print = w.displ[w.print_ptr+1] = v
        w.print_ptr += 1
    end
end

@inline function calc_score(iat::Int, jat::Int, v1::Int, v2::Int, seq1::Int, seq2::Int)
    @inbounds begin
        i = seq_array[seq1][v1+iat]
        j = seq_array[seq2][v2+jat]
        return matrix[i*NUMRES+j+1]
    end
end

function get_matrix(matptr::Vector{Cint}, xref::Vector{Int}, scale::Int)
    gg_score = 0
    gr_score = 0
    for i in 0:max_aa, j in 0:max_aa
        matrix[i*NUMRES+j+1] = 0
    end
    ix = 0
    maxres = 0
    for i in 0:max_aa
        ti = xref[i+1]
        for j in 0:i
            tj = xref[j+1]
            if ti != -1 && tj != -1
                k = matptr[ix+1]
                if ti == tj
                    matrix[ti*NUMRES+ti+1] = k * scale
                    maxres += 1
                else
                    matrix[ti*NUMRES+tj+1] = k * scale
                    matrix[tj*NUMRES+ti+1] = k * scale
                end
                ix += 1
            end
        end
    end
    maxres -= 1
    av3 = 0
    for i in 0:max_aa, j in 0:i-1
        av3 += matrix[i*NUMRES+j+1]
    end
    av3 = div(av3, trunc(Int, Float64(maxres * maxres - maxres) / 2))
    global mat_avscore = -av3
    for i in 0:gap_pos1-1
        matrix[i*NUMRES+gap_pos1+1] = gr_score
        matrix[gap_pos1*NUMRES+i+1] = gr_score
        matrix[i*NUMRES+gap_pos2+1] = gr_score
        matrix[gap_pos2*NUMRES+i+1] = gr_score
    end
    matrix[gap_pos1*NUMRES+gap_pos1+1] = gg_score
    matrix[gap_pos2*NUMRES+gap_pos2+1] = gg_score
    matrix[gap_pos2*NUMRES+gap_pos1+1] = gg_score
    matrix[gap_pos1*NUMRES+gap_pos2+1] = gg_score
    maxres += 2
    return maxres
end

# -> se1, se2, maxscore
function forward_pass(ia::Vector{Int8}, ib::Vector{Int8}, n::Int, m::Int, g::Int, gh::Int, w::Workspace)
    HH, DD = w.HH, w.DD
    maxscore = se1 = se2 = 0
    @inbounds for i in 0:m
        HH[i+1] = 0
        DD[i+1] = -g
    end
    @inbounds for i in 1:n
        hh = p = 0
        f = -g
        for j in 1:m
            f -= gh
            t = hh - g - gh
            f < t && (f = t)
            DD[j+1] -= gh
            t = HH[j+1] - g - gh
            DD[j+1] < t && (DD[j+1] = t)
            hh = p + matrix[ia[i]*NUMRES+ib[j]+1]
            hh < f && (hh = f)
            hh < DD[j+1] && (hh = DD[j+1])
            hh < 0 && (hh = 0)
            p = HH[j+1]
            HH[j+1] = hh
            if hh > maxscore
                maxscore = hh
                se1 = i
                se2 = j
            end
        end
    end
    return se1, se2, maxscore
end

# -> sb1, sb2
function reverse_pass(ia::Vector{Int8}, ib::Vector{Int8}, se1::Int, se2::Int, maxscore::Int, g::Int, gh::Int,
                      w::Workspace)
    HH, DD = w.HH, w.DD
    cost = 0
    sb1 = sb2 = 1
    @inbounds for i in se2:-1:1
        HH[i+1] = -1
        DD[i+1] = -1
    end
    @inbounds for i in se1:-1:1
        hh = f = -1
        p = i == se1 ? 0 : -1
        for j in se2:-1:1
            f -= gh
            t = hh - g - gh
            f < t && (f = t)
            DD[j+1] -= gh
            t = HH[j+1] - g - gh
            DD[j+1] < t && (DD[j+1] = t)
            hh = p + matrix[ia[i]*NUMRES+ib[j]+1]
            hh < f && (hh = f)
            hh < DD[j+1] && (hh = DD[j+1])
            p = HH[j+1]
            HH[j+1] = hh
            if hh > cost
                cost = hh
                sb1 = i
                sb2 = j
                cost >= maxscore && break
            end
        end
        cost >= maxscore && break
    end
    return sb1, sb2
end

function diff(A::Int, B::Int, M::Int, N::Int, tb::Int, te::Int, w::Workspace, seq1::Int, seq2::Int,
              g::Int, gh::Int)::Int
    if N <= 0
        M > 0 && del(M, w)
        return -tbgap(M, tb, gh)
    end
    if M <= 1
        if M <= 0
            add(N, w)
            return -tbgap(N, tb, gh)
        end
        midh = -(tb + gh) - tegap(N, te, gh)
        hh = -(te + gh) - tbgap(N, tb, gh)
        hh > midh && (midh = hh)
        midj = 0
        for j in 1:N
            hh = calc_score(1, j, A, B, seq1, seq2) - tegap(N - j, te, gh) - tbgap(j - 1, tb, gh)
            if hh > midh
                midh = hh
                midj = j
            end
        end
        if midj == 0
            del(1, w)
            add(N, w)
        else
            midj > 1 && add(midj - 1, w)
            @inbounds w.displ[w.print_ptr+1] = w.last_print = 0
            w.print_ptr += 1
            midj < N && add(N - midj, w)
        end
        return midh
    end
    HH, DD, RR, SS = w.HH, w.DD, w.RR, w.SS
    @inbounds begin
        midi = M ÷ 2
        HH[1] = 0
        t = -tb
        for j in 1:N
            HH[j+1] = t = t - gh
            DD[j+1] = t - g
        end
        t = -tb
        for i in 1:midi
            s = HH[1]
            HH[1] = hh = t = t - gh
            f = t - g
            for j in 1:N
                hh = hh - g - gh
                f = f - gh
                hh > f && (f = hh)
                hh = HH[j+1] - g - gh
                e = DD[j+1] - gh
                hh > e && (e = hh)
                hh = s + calc_score(i, j, A, B, seq1, seq2)
                f > hh && (hh = f)
                e > hh && (hh = e)
                s = HH[j+1]
                HH[j+1] = hh
                DD[j+1] = e
            end
        end
        DD[1] = HH[1]
        RR[N+1] = 0
        t = -te
        for j in N-1:-1:0
            RR[j+1] = t = t - gh
            SS[j+1] = t - g
        end
        t = -te
        for i in M-1:-1:midi
            s = RR[N+1]
            RR[N+1] = hh = t = t - gh
            f = t - g
            for j in N-1:-1:0
                hh = hh - g - gh
                f = f - gh
                hh > f && (f = hh)
                hh = RR[j+1] - g - gh
                e = SS[j+1] - gh
                hh > e && (e = hh)
                hh = s + calc_score(i + 1, j + 1, A, B, seq1, seq2)
                f > hh && (hh = f)
                e > hh && (hh = e)
                s = RR[j+1]
                RR[j+1] = hh
                SS[j+1] = e
            end
        end
        SS[N+1] = RR[N+1]
        midh = HH[1] + RR[1]
        midj = 0
        type = 1
        for j in 0:N
            hh = HH[j+1] + RR[j+1]
            if hh >= midh && (hh > midh || (HH[j+1] != DD[j+1] && RR[j+1] == SS[j+1]))
                midh = hh
                midj = j
            end
        end
        for j in N:-1:0
            hh = DD[j+1] + SS[j+1] + g
            if hh > midh
                midh = hh
                midj = j
                type = 2
            end
        end
    end
    if type == 1
        diff(A, B, midi, midj, tb, g, w, seq1, seq2, g, gh)
        diff(A + midi, B + midj, M - midi, N - midj, g, te, w, seq1, seq2, g, gh)
    else
        diff(A, B, midi - 1, midj, tb, 0, w, seq1, seq2, g, gh)
        del(2, w)
        diff(A + midi + 1, B + midj, M - midi - 1, N - midj, 0, te, w, seq1, seq2, g, gh)
    end
    return midh
end

function tracepath(tsb1::Int, tsb2::Int, w::Workspace, seq1::Int, seq2::Int)
    displ = w.displ
    i1 = tsb1
    i2 = tsb2
    pos = 0
    count = 0
    @inbounds for i in 1:w.print_ptr-1
        if displ[i+1] == 0
            c1 = seq_array[seq1][i1]
            c2 = seq_array[seq2][i2]
            c1 != gap_pos1 && c1 != gap_pos2 && c1 == c2 && (count += 1)
            i1 += 1
            i2 += 1
            pos += 1
        elseif (k = displ[i+1]) > 0
            i2 += k
            pos += k
        else
            i1 -= k
            pos -= k
        end
    end
    return 100.0 * count
end

function pairalign_seq()
    maxres = get_matrix(gon250mt, def_aa_xref, 10)
    maxres == 0 && return -1
    w = Workspace()
    for si in 0:nseqs-1
        n = seqlen_array[si+1]
        len1 = 0
        for i in 1:n
            c = seq_array[si+1][i]
            c != gap_pos1 && c != gap_pos2 && (len1 += 1)
        end
        for sj in si+1:nseqs-1
            m = seqlen_array[sj+1]
            if n == 0 || m == 0
                seq_output[si*nseqs+sj+1] = 1
            else
                len2 = 0
                for i in 1:m
                    c = seq_array[sj+1][i]
                    c != gap_pos1 && c != gap_pos2 && (len2 += 1)
                end
                if dnaFlag
                    g = trunc(Int, 2 * INT_SCALE * pw_go_penalty * gap_open_scale)
                    gh = trunc(Int, INT_SCALE * pw_ge_penalty * gap_extend_scale)
                else
                    gg = pw_go_penalty + log(Float64(min(n, m)))
                    g = trunc(Int, mat_avscore <= 0 ? 2 * INT_SCALE * gg : 2 * mat_avscore * gg * gap_open_scale)
                    gh = trunc(Int, INT_SCALE * pw_ge_penalty)
                end
                seq1 = si + 1
                seq2 = sj + 1
                se1, se2, maxscore = forward_pass(seq_array[seq1], seq_array[seq2], n, m, g, gh, w)
                sb1, sb2 = reverse_pass(seq_array[seq1], seq_array[seq2], se1, se2, maxscore, g, gh, w)
                w.print_ptr = 1
                w.last_print = 0
                diff(sb1 - 1, sb2 - 1, se1 - sb1 + 1, se2 - sb2 + 1, 0, 0, w, seq1, seq2, g, gh)
                mm_score = tracepath(sb1, sb2, w, seq1, seq2)
                if len1 == 0 || len2 == 0
                    mm_score = 0.0
                else
                    mm_score /= Float64(min(len1, len2))
                end
                seq_output[si*nseqs+sj+1] = trunc(Cint, mm_score)
            end
        end
    end
    return 0
end

function init_matrix()
    global gap_pos1 = NUMRES - 2
    global gap_pos2 = NUMRES - 1
    global max_aa = length(amino_acid_codes) - 2
    def_aa_xref[1:NUMRES] .= -1
    for i in 0:length(amino_acid_order)-1
        for j in 0:length(amino_acid_codes)-1
            if amino_acid_order[i+1] == amino_acid_codes[j+1]
                def_aa_xref[i+1] = j
                break
            end
        end
    end
end

function fill_chartab(chartab::Vector{UInt8})
    fill!(chartab, 0)
    for c in codeunits(amino_acid_codes)
        chartab[c+1] = chartab[UInt8(lowercase(Char(c)))+1] = c
    end
end

function encode(seq::Vector{UInt8}, l::Int)
    naseq = Vector{Int8}(undef, l + 1)
    for i in 1:l
        if seq[i] == UInt8('-')
            naseq[i] = gap_pos2
        else
            j = findfirst(==(seq[i]), codeunits(amino_acid_codes))
            naseq[i] = j === nothing ? -1 : j - 1
        end
    end
    naseq[l+1] = -3
    return naseq
end

# fgets(line, MAXLINE+1, fin): the next line of at most MAXLINE bytes, nothing at end of file
function fgets(fin::IO)
    eof(fin) && return nothing
    line = UInt8[]
    while length(line) < MAXLINE && !eof(fin)
        c = read(fin, UInt8)
        push!(line, c)
        c == UInt8('\n') && break
    end
    return line
end

# -> name, residues; `line` is C's static line buffer
function get_seq(line::Base.RefValue{Vector{UInt8}}, chartab::Vector{UInt8}, fin::IO)
    while isempty(line[]) || line[][1] != UInt8('>')
        l = fgets(fin)
        l === nothing && break
        line[] = l
    end
    l = line[]
    len = length(l)
    i = 1
    while i < len && l[i+1] == UInt8(' ')
        i += 1
    end
    j = i
    while j < len && l[j+1] != UInt8(' ')
        j += 1
    end
    name = String(l[i+1:j])
    seq = UInt8[]
    while (l = fgets(fin)) !== nothing
        line[] = l
        c = 0x00
        for k in 1:length(l)
            c = l[k]
            (c == UInt8('\n') || c == 0x00 || c == UInt8('>')) && break
            c < 0x80 && c == chartab[c+1] && push!(seq, c)
        end
        c == UInt8('>') && break
    end
    return name, seq
end

function readseqs(filename::String)
    fin = try
        open(filename, "r")
    catch
        @bots_message("Could not open sequence file (%s)\n", filename)
        exit(-1)
    end
    head = fgets(fin)
    m = head === nothing ? nothing : match(r"^Number\s*of\s*sequences\s*is\s*([+-]?\d+)", String(head))
    if m === nothing
        @bots_message("Sequence file is bogus (%s)\n", filename)
        exit(-1)
    end
    no_seqs = parse(Int, m[1])
    chartab = Vector{UInt8}(undef, 128)
    fill_chartab(chartab)
    @bots_message("Sequence format is Pearson\n")
    resize!(names, no_seqs)
    resize!(seq_array, no_seqs)
    resize!(seqlen_array, no_seqs)
    line = Ref(UInt8[])
    for i in 1:no_seqs
        names[i], seq1 = get_seq(line, chartab, fin)
        seqlen_array[i] = length(seq1)
        seq_array[i] = encode(seq1, length(seq1))
    end
    close(fin)
    return no_seqs
end

function pairalign_init(filename::String)
    isempty(filename) && bots_error(0, "Please specify an input file with the -f option\n")
    init_matrix()
    global nseqs = readseqs(filename)
    @bots_message("Multiple Pairwise Alignment (%d sequences)\n", nseqs)
    for i in 1:nseqs
        @bots_debug("Sequence %d: %s %6.d aa\n", i, names[i], seqlen_array[i])
    end
    if clustalw
        global gap_open_scale = 0.6667
        global gap_extend_scale = 0.751
    else
        global gap_open_scale = 1.0
        global gap_extend_scale = 1.0
    end
    if dnaFlag
        global pw_go_penalty = 15.00
        global pw_ge_penalty = 6.66
    else
        global pw_go_penalty = 10.0
        global pw_ge_penalty = 0.1
    end
end

align_init() = (global bench_output = zeros(Cint, nseqs * nseqs); nothing)

function align_seq_init()
    global seq_output = zeros(Cint, nseqs * nseqs)
    global bench_output = Vector{Cint}(undef, nseqs * nseqs)
    return
end

function align_end()
    for i in 0:nseqs-1, j in 0:nseqs-1
        if bench_output[i*nseqs+j+1] != 0
            @bots_debug("Benchmark sequences (%d:%d) Aligned. Score: %d\n", i + 1, j + 1, bench_output[i*nseqs+j+1])
        end
    end
end

function align_verify()
    result = BOTS_RESULT_SUCCESSFUL
    for i in 0:nseqs-1, j in 0:nseqs-1
        if bench_output[i*nseqs+j+1] != seq_output[i*nseqs+j+1]
            @bots_message("Error: Optimized prot. (%3d:%3d)=%5d Sequential prot. (%3d:%3d)=%5d\n",
                          i + 1, j + 1, bench_output[i*nseqs+j+1], i + 1, j + 1, seq_output[i*nseqs+j+1])
            result = BOTS_RESULT_UNSUCCESSFUL
        end
    end
    return result
end

# bots_main keywords of app-desc.h but the name and kernel
const ALIGNMENT_APP = (
    parameters = () -> bots_arg_file,
    arg_file = "Protein sequences file (mandatory)",
    app_init = () -> pairalign_init(bots_arg_file),
    kernel_init = align_init,
    kernel_fini = align_end,
    seq_init = align_seq_init,
    kernel_seq = pairalign_seq,
    check_uses_seq_result = true,
    check = align_verify)
