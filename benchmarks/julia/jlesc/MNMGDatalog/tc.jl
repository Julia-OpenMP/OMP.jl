# jlesc MNMGDatalog: port of jlesc/openmp/MNMGDatalog/tc.cpp (USE_TARGET=1, TC_MAPPED_MEM=0) (no license stated)
include(joinpath(@__DIR__, "..", "common", "tasking.jl"))
using Printf

const TC_VERSION = USE_TASKGRAPH ? "cudagraph" : "baseline"
const TC_EMPTY64 = 0xffffffffffffffff
const TC_WORKERS_DEFAULT = 1 << 21
const TC_LOAD_HEADROOM = 2
const TC_PROBE_MAX_SLOTS = 1 << 32
const ENTITY_SIZE = 2 * sizeof(Int32) # struct Entity { int key; int value; }

"Device-only buffer from `omp_target_alloc`, reached in target regions with `is_device_ptr`."
struct DevPtr{T}
    ptr::Ptr{T}
end
DevPtr{T}() where {T} = DevPtr{T}(C_NULL)
@inline Base.getindex(p::DevPtr, i::Integer) = unsafe_load(p.ptr, i % Int)
@inline Base.setindex!(p::DevPtr{T}, v::T, i::Integer) where {T} = unsafe_store!(p.ptr, v, i % Int)
# address of `p[i]`, the locator of `depend(in: p[1])`
@inline Base.pointer(p::DevPtr{T}, i::Integer = 1) where {T} = p.ptr + (i - 1) * sizeof(T)
isnull(p::DevPtr) = p.ptr == C_NULL

# Edge table: DevPtr{Int32} of interleaved Entity slots, so the CAS can target a key.
@inline key_idx(pos) = 2pos + 1
@inline value_idx(pos) = 2pos + 2

# ---- device helpers ----

@inline function tc_get_position(key::Int32, cap::Int32)
    key ⊻= key >> 16
    key *= 0x85ebca6b % Int32
    key ⊻= key >> 13
    key *= 0xc2b2ae35 % Int32
    key ⊻= key >> 16
    return key & (cap - Int32(1))
end

@inline function tc_hash64(k::UInt64, cap::Int)
    k ⊻= k >> 30
    k *= 0xbf58476d1ce4e5b9
    k ⊻= k >> 27
    k *= 0x94d049bb133111eb
    k ⊻= k >> 31
    return k & ((cap - 1) % UInt64)
end

@inline tc_pack(a::Int32, b::Int32) = (UInt64(a % UInt32) << 32) | UInt64(b % UInt32)

"CAS: atomically set `x[i] = desired` iff `x[i] == expected`; return the old value."
@inline function tc_cas!(x, i::Integer, expected::T, desired::T) where {T}
    local old::T
    @inbounds @pragma "omp atomic compare capture" begin
        old = x[i]
        if x[i] == expected
            x[i] = desired
        end
    end
    return old
end

"Fetch-add: return the old value, then `x[i] += v`."
@inline function tc_fetch_add!(x, i::Integer, v::T) where {T}
    local old::T
    @inbounds @pragma "omp atomic capture" begin
        old = x[i]
        x[i] += v
    end
    return old
end

"Insert `key` into the open-addressing result set; whether it is a new fact."
@inline function tc_set_insert(set, cap::Int, key::UInt64, overflow)::Bool
    mask = (cap - 1) % UInt64
    pos = tc_hash64(key, cap)
    for _ in 1:cap
        old = tc_cas!(set, pos + 1, TC_EMPTY64, key)
        old == TC_EMPTY64 && return true
        old == key && return false
        pos = (pos + 1) & mask
    end
    @inbounds overflow[1] = Int32(1)
    return false
end

@inline function tc_build_one(i, edges, table, cap::Int32, overflow)
    key = edges[2i+1]
    value = edges[2i+2]
    pos = tc_get_position(key, cap)
    for _ in 1:cap
        existing = tc_cas!(table, key_idx(pos), Int32(-1), key)
        if existing == -1
            table[value_idx(pos)] = value
            return
        end
        pos = (pos + Int32(1)) & (cap - Int32(1))
    end
    @inbounds overflow[1] = Int32(1)
    return
end

@inline function tc_init_base_one(i, edges, set, rcap::Int, frontier, fcap::Int32, fsize, rcount, overflow)
    a = edges[2i+1]
    b = edges[2i+2]
    p = tc_pack(a, b)
    if tc_set_insert(set, rcap, p, overflow)
        w = tc_fetch_add!(fsize, 1, Int32(1))
        if w % UInt32 < fcap % UInt32
            frontier[w+1] = p
        else
            @inbounds overflow[1] = Int32(1)
        end
        tc_fetch_add!(rcount, 1, UInt64(1))
    end
end

@inline function tc_expand_one(i, edge_table, edge_cap::Int32, frontier, set, rcap::Int, new_frontier,
                               nfcap::Int32, new_count, rcount, overflow)
    f = frontier[i+1]
    a = (f >> 32) % Int32
    b = (f & 0xffffffff) % Int32
    pos = tc_get_position(b, edge_cap)
    while true
        k = edge_table[key_idx(pos)]
        if k == b
            c = edge_table[value_idx(pos)]
            np = tc_pack(a, c)
            if tc_set_insert(set, rcap, np, overflow)
                w = tc_fetch_add!(new_count, 1, Int32(1))
                if w % UInt32 < nfcap % UInt32
                    new_frontier[w+1] = np
                else
                    @inbounds overflow[1] = Int32(1)
                end
                tc_fetch_add!(rcount, 1, UInt64(1))
            end
        elseif k == -1
            break
        end
        pos = (pos + Int32(1)) & (edge_cap - Int32(1))
    end
end

@inline function tc_compact_one(i, set, out, out_count)
    s = set[i+1]
    if s != TC_EMPTY64
        w = tc_fetch_add!(out_count, 1, UInt64(1))
        out[w+1] = s
    end
end

# ---- host <-> device memory ----

global g_dev::Cint = 0
global g_host::Cint = 0

dalloc(::Type{T}, nb) where {T} = DevPtr{T}(Ptr{T}(omp_target_alloc(nb, g_dev)))
dfree(p::DevPtr) = isnull(p) || omp_target_free(p.ptr, g_dev)
to_dev(d::DevPtr, s::Array, nb) = GC.@preserve s omp_target_memcpy(d.ptr, pointer(s), nb, 0, 0, g_dev, g_host)
from_dev(d::Array, s::DevPtr, nb) = GC.@preserve d omp_target_memcpy(pointer(d), s.ptr, nb, 0, 0, g_host, g_dev)

global g_trace::Bool = false

"TC_TRACE=1: one flushed stderr line per kernel dispatch."
macro tc_trace(fmt, args...)
    quote
        if g_trace
            @printf(stderr, $("# TC_TRACE " * fmt * "\n"), $(map(esc, args)...))
            flush(stderr)
        end
    end
end

env_flag(name) = (v = get(ENV, name, ""); !isempty(v) && v[1] != '0')

function fill_edge_table(table::DevPtr{Int32}, cap::Int32)
    @tc_trace("-> fill_edge_table  cap=%d", cap)
    @pragma "omp target teams distribute parallel for is_device_ptr(table)" for i in 0:cap-1
        table[key_idx(i)] = Int32(-1)
        table[value_idx(i)] = Int32(-1)
    end
end

function fill_result_set(set::DevPtr{UInt64}, cap::Int)
    @tc_trace("-> fill_result_set  cap=%d", cap)
    @pragma "omp target teams distribute parallel for is_device_ptr(set)" for i in 0:cap-1
        set[i+1] = TC_EMPTY64
    end
end

tc_read_u64(dev::DevPtr{UInt64}) = (h = UInt64[0]; from_dev(h, dev, sizeof(UInt64)); h[1])

function tc_dcheck(p::DevPtr, what, bytes)
    if isnull(p)
        @printf(stderr, "ERROR: allocation of %s (%d bytes) returned NULL.\n       %s.\n", what, bytes,
                "omp_target_alloc failed or is not implemented by the OpenMP runtime in use")
        exit(2)
    end
    return p
end

@enum CapSource CAP_OVERRIDE CAP_CACHED CAP_DISCOVERED

Base.@kwdef mutable struct TCContext
    n_edges::Int32 = 0
    input_rows::Int32 = 0
    d_edges::DevPtr{Int32} = DevPtr{Int32}()

    d_edge_table::DevPtr{Int32} = DevPtr{Int32}()
    edge_cap::Int32 = 0

    d_result_set::DevPtr{UInt64} = DevPtr{UInt64}()
    result_cap::Int = 0

    d_frontier::DevPtr{UInt64} = DevPtr{UInt64}()
    d_new_frontier::DevPtr{UInt64} = DevPtr{UInt64}()
    frontier_cap::Int32 = 0

    n_workers::Int32 = 1

    d_frontier_size::DevPtr{Int32} = DevPtr{Int32}()
    # host scalars with a device copy (map), read back every instance by k_writeback
    new_count::Vector{Int32} = Int32[]
    overflow::Vector{Int32} = Int32[]
    d_result_count::DevPtr{UInt64} = DevPtr{UInt64}()

    capacity_mult::Int = 0
    trace_round::Int32 = 0

    max_node::Int32 = 0
    sized_tc::UInt64 = 0
    sized_peak::Int = 0
    cap_source::CapSource = CAP_OVERRIDE
    t_sizing::Float64 = 0.0

    t_fileio::Float64 = 0.0
    t_h2d::Float64 = 0.0
    t_setup::Float64 = 0.0
    peak_mem_mb::Float64 = 0.0
end

function tc_check_overflow(ctx::TCContext, what, instance)
    (isempty(ctx.overflow) || ctx.overflow[1] == 0) && return

    print(stderr, "\nERROR: $what overflow")
    instance >= 0 && print(stderr, " at instance $instance")
    print(stderr, ".\n")

    if ctx.result_cap > 0
        @printf(stderr, "       %d edges, capacity_mult=%d  ->  result_cap=%d slots (%.2f GB),\n       frontier_cap=%d slots (%.2f GB each).\n       The transitive closure does not fit: the result set must hold\n       >= ~2x TC. Re-run with a larger capacity_mult (arg 2); see the\n       capacity table in README.md for the per-dataset values.\n",
                ctx.input_rows, ctx.capacity_mult, ctx.result_cap, ctx.result_cap * sizeof(UInt64) / 1024.0^3,
                ctx.frontier_cap, ctx.frontier_cap * sizeof(UInt64) / 1024.0^3)
    else
        @printf(stderr, "       %d edges, edge_cap=%d slots. The edge table could not absorb the\n       input: it was either full or never initialised to the -1 marker.\n",
                ctx.input_rows, ctx.edge_cap)
    end
    exit(2)
end

# ---- setup / finalize kernels (blocking) ----

function build_edges(ctx::TCContext)
    n = ctx.n_edges; cap = ctx.edge_cap
    edges = ctx.d_edges; table = ctx.d_edge_table; ov = ctx.overflow
    @tc_trace("-> build_edges      n=%d edge_cap=%d", n, cap)
    @pragma "omp target teams distribute parallel for is_device_ptr(edges, table) map(present: ov)" for i in 0:n-1
        tc_build_one(i, edges, table, cap, ov)
    end
end

function init_base(ctx::TCContext)
    n = ctx.n_edges; fcap = ctx.frontier_cap; rcap = ctx.result_cap
    edges = ctx.d_edges; set = ctx.d_result_set
    fr = ctx.d_frontier; fs = ctx.d_frontier_size
    rc = ctx.d_result_count; ov = ctx.overflow
    @tc_trace("-> init_base        n=%d rcap=%d fcap=%d", n, rcap, fcap)
    @pragma "omp target teams distribute parallel for is_device_ptr(edges, set, fr, fs, rc) map(present: ov)" for i in 0:n-1
        tc_init_base_one(i, edges, set, rcap, fr, fcap, fs, rc, ov)
    end
end

function compact(ctx::TCContext, out::DevPtr{UInt64}, out_count::DevPtr{UInt64})
    set = ctx.d_result_set; cap = ctx.result_cap
    @tc_trace("-> compact          rcap=%d", cap)
    @pragma "omp target teams distribute parallel for is_device_ptr(set, out, out_count)" for i in 0:cap-1
        tc_compact_one(i, set, out, out_count)
    end
end

# ---- fixpoint kernels (the recorded / replayed round) ----
# Grid-stride loops over the fixed host worker count: the sizes are read on the device.

function k_reset(ctx::TCContext)
    nc = ctx.new_count
    @tc_trace("   -> k_reset")
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(out: nc[1]) map(present: nc)" begin
        @inbounds nc[1] = Int32(0)
    end
end

function k_expand(ctx::TCContext)
    et = ctx.d_edge_table; ec = ctx.edge_cap
    fr = ctx.d_frontier; fs = ctx.d_frontier_size
    rs = ctx.d_result_set; rc = ctx.result_cap
    nf = ctx.d_new_frontier; nfc = ctx.frontier_cap
    ncnt = ctx.new_count; rcnt = ctx.d_result_count; ov = ctx.overflow
    nw = ctx.n_workers
    @tc_trace("   -> k_expand     nw=%d edge_cap=%d rcap=%d nfcap=%d", nw, ec, rc, nfc)
    @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: fs[1], fr[1]) depend(inout: rs[1], ncnt[1], rcnt[1], ov[1]) depend(out: nf[1]) is_device_ptr(et, fr, fs, rs, nf, rcnt) map(present: ncnt, ov)" for t in 0:nw-1
        n = fs[1]
        i = t
        while i < n
            tc_expand_one(i, et, ec, fr, rs, rc, nf, nfc, ncnt, rcnt, ov)
            i += nw
        end
    end
end

function k_promote(ctx::TCContext)
    fr = ctx.d_frontier; nf = ctx.d_new_frontier; nc = ctx.new_count
    nw = ctx.n_workers; nfc = ctx.frontier_cap
    @tc_trace("   -> k_promote    nw=%d nfcap=%d", nw, nfc)
    @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: nc[1], nf[1]) depend(out: fr[1]) is_device_ptr(fr, nf) map(present: nc)" for t in 0:nw-1
        n = @inbounds nc[1] < nfc ? nc[1] : nfc
        i = t
        while i < n
            fr[i+1] = nf[i+1]
            i += nw
        end
    end
end

function k_set_sizes(ctx::TCContext)
    fs = ctx.d_frontier_size; nc = ctx.new_count; nfc = ctx.frontier_cap
    @tc_trace("   -> k_set_sizes  nfcap=%d", nfc)
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(in: nc[1]) depend(out: fs[1]) is_device_ptr(fs) map(present: nc)" begin
        fs[1] = @inbounds nc[1] < nfc ? nc[1] : nfc
    end
end

function k_writeback(ctx::TCContext)
    nc = ctx.new_count; ov = ctx.overflow
    @tc_trace("   -> k_writeback")
    @pragma "omp target update replayable(USE_TASKGRAPH) from(nc, ov) nowait depend(in: nc[1], ov[1])"
end

function tc_round(ctx::TCContext)
    @tc_trace("== round %d  (prev nc=%d)", ctx.trace_round, ctx.new_count[1])
    ctx.trace_round += Int32(1)
    k_reset(ctx)
    k_expand(ctx)
    k_promote(ctx)
    k_set_sizes(ctx)
    k_writeback(ctx)
end

function tc_warmup(ctx::TCContext, nrounds::Int)
    for i in 0:nrounds-1
        tc_round(ctx)
        @pragma "omp taskwait"
        tc_check_overflow(ctx, "result set / frontier (warm-up)", i)
    end
end

"The fixpoint solve (inside the single region); returns the number of rounds, fills `times`."
function tc_run_fixpoint(ctx::TCContext, times::Vector{Float64}, unroll::Int)
    nc = ctx.new_count
    nc[1] = 1 # prime: enter the loop (host copy only)

    r0 = Ref(omp_get_wtime())

    rounds = taskgraph_loop(unroll, done -> nc[1] > 0, (inst, done) -> begin
        @pragma "omp taskwait"
        now = omp_get_wtime()
        push!(times, (now - r0[]) / unroll)
        r0[] = now
        tc_check_overflow(ctx, "result set / frontier", inst)
    end) do
        tc_round(ctx)
    end

    return rounds
end

# ---- host helpers ----

tc_now() = time_ns() / 1e9

function tc_read_bin(path)
    ispath(path) || (println(stderr, "Cannot stat input file ", path); exit(1))
    n = filesize(path) ÷ (2 * sizeof(Int32))
    data = Vector{Int32}(undef, 2n)
    open(io -> read!(io, data), path)
    hi = maximum(data; init = Int32(0))
    return data, Int32(n), hi
end

tc_next_pow2(v) = (p = 1; while p < v; p <<= 1; end; p)

function tc_mean_std(v)
    n = length(v)
    n <= 0 && return 0.0, 0.0
    m = 0.0
    for x in v; m += x; end
    m /= n
    s = 0.0
    for x in v; s += (x - m) * (x - m); end
    return m, n > 1 ? sqrt(s / (n - 1)) : 0.0
end

# ---- setup / reset / teardown ----

"TC_VERIFY=1: read the edge table back and count the occupied slots."
function tc_verify_edge_table(ctx::TCContext, stage, expected)
    env_flag("TC_VERIFY") || return
    nb = ctx.edge_cap * ENTITY_SIZE
    h = Vector{Int32}(undef, 2ctx.edge_cap)
    from_dev(h, ctx.d_edge_table, nb)
    occupied, first = 0, -1
    for i in 0:ctx.edge_cap-1
        if h[key_idx(i)] != -1
            occupied += 1
            first < 0 && (first = i)
        end
    end
    @printf(stderr, "# TC_VERIFY [%-11s]: edge_cap=%d occupied=%d expected=%d  %s  (first occupied slot %d)\n",
            stage, ctx.edge_cap, occupied, expected, occupied == expected ? "OK" : "*** MISMATCH ***", first)
end

"Phase 1 of setup: the input, the edge table and the two host scalars."
function tc_setup_input(ctx::TCContext, input_file)
    global g_dev = omp_get_default_device()
    global g_host = omp_get_initial_device()
    @pragma "omp target" begin end

    t0 = tc_now()
    edges_host, ctx.n_edges, ctx.max_node = tc_read_bin(input_file)
    ctx.input_rows = ctx.n_edges
    ctx.t_fileio = tc_now() - t0

    t0 = tc_now()
    nb = ctx.n_edges * 2 * sizeof(Int32)
    ctx.d_edges = tc_dcheck(dalloc(Int32, nb), "edges", nb)
    to_dev(ctx.d_edges, edges_host, nb)
    ctx.t_h2d = tc_now() - t0

    t0 = tc_now()
    ctx.overflow = Int32[0]
    ov = ctx.overflow
    @pragma "omp target enter data map(to: ov)"

    ctx.new_count = Int32[0]
    new_count = ctx.new_count
    @pragma "omp target enter data map(alloc: new_count)"

    ctx.edge_cap = tc_next_pow2(ceil(Int, ctx.n_edges / 0.6))
    ctx.edge_cap < 2 && (ctx.edge_cap = 2)
    nb = ctx.edge_cap * ENTITY_SIZE
    ctx.d_edge_table = tc_dcheck(dalloc(Int32, nb), "edge table", nb)
    fill_edge_table(ctx.d_edge_table, ctx.edge_cap)
    tc_verify_edge_table(ctx, "after fill", 0)
    build_edges(ctx)
    @pragma "omp target update from(ov)"
    tc_check_overflow(ctx, "edge table", -1)
    tc_verify_edge_table(ctx, "after build", ctx.n_edges)

    ctx.t_setup = tc_now() - t0
end

"Phase 2: the size-dependent buffers; with `try_only`, false instead of aborting on failure."
function tc_alloc_fixpoint(ctx::TCContext, rcap::Int, fcap::Int, try_only::Bool)
    ctx.result_cap = rcap
    ctx.frontier_cap = fcap % Int32

    nworkers = TC_WORKERS_DEFAULT
    wenv = get(ENV, "TC_WORKERS", "")
    isempty(wenv) || (nworkers = parse(Int, wenv))
    nworkers < 1 && (nworkers = 1)
    nworkers > ctx.frontier_cap && (nworkers = Int(ctx.frontier_cap))
    ctx.n_workers = nworkers % Int32

    nb_set = rcap * sizeof(UInt64)
    nb_fr = fcap * sizeof(UInt64)

    ctx.d_result_set = dalloc(UInt64, nb_set)
    ctx.d_frontier = dalloc(UInt64, nb_fr)
    ctx.d_new_frontier = dalloc(UInt64, nb_fr)
    ctx.d_frontier_size = dalloc(Int32, sizeof(Int32))
    ctx.d_result_count = dalloc(UInt64, sizeof(UInt64))

    ok = !isnull(ctx.d_result_set) && !isnull(ctx.d_frontier) && !isnull(ctx.d_new_frontier) &&
         !isnull(ctx.d_frontier_size) && !isnull(ctx.d_result_count)
    if !ok
        if try_only
            tc_free_fixpoint(ctx)
            return false
        end
        tc_dcheck(ctx.d_result_set, "result set", nb_set)
        tc_dcheck(ctx.d_frontier, "frontier", nb_fr)
        tc_dcheck(ctx.d_new_frontier, "new frontier", nb_fr)
        tc_dcheck(ctx.d_frontier_size, "frontier size", sizeof(Int32))
        tc_dcheck(ctx.d_result_count, "result count", sizeof(UInt64))
    end

    ctx.peak_mem_mb = (ctx.n_edges * 2 * sizeof(Int32) + ctx.edge_cap * ENTITY_SIZE + nb_set + 2 * nb_fr) /
                      (1024.0 * 1024.0)
    return true
end

function tc_free_fixpoint(ctx::TCContext)
    dfree(ctx.d_result_set); ctx.d_result_set = DevPtr{UInt64}()
    dfree(ctx.d_frontier); ctx.d_frontier = DevPtr{UInt64}()
    dfree(ctx.d_new_frontier); ctx.d_new_frontier = DevPtr{UInt64}()
    dfree(ctx.d_frontier_size); ctx.d_frontier_size = DevPtr{Int32}()
    dfree(ctx.d_result_count); ctx.d_result_count = DevPtr{UInt64}()
end

"Re-seed the fixpoint state (buffer addresses stay stable for a recorded graph)."
function tc_reset_state(ctx::TCContext)
    ov = ctx.overflow
    fill_result_set(ctx.d_result_set, ctx.result_cap)
    to_dev(ctx.d_frontier_size, Int32[0], sizeof(Int32))
    to_dev(ctx.d_result_count, UInt64[0], sizeof(UInt64))
    ov[1] = 0
    @pragma "omp target update to(ov)"
    init_base(ctx)
end

# ---- capacity: discovered, not configured ----

tc_cache_path() = (p = get(ENV, "TC_CACHE", ""); isempty(p) ? "tc_capacity.cache" : p)

tc_basename(path) = (i = findlast('/', path); i === nothing ? path : path[i+1:end])

"`(tc, peak)` cached for the dataset, or nothing. Lines: `<basename> <edges> <tc> <peak_frontier>`."
function tc_cache_lookup(input_file, n_edges)
    path = tc_cache_path()
    isfile(path) || return nothing
    want = tc_basename(input_file)
    for line in eachline(path)
        startswith(line, '#') && continue
        f = split(line)
        length(f) >= 4 || continue
        e, t, pk = tryparse(Int, f[2]), tryparse(UInt64, f[3]), tryparse(Int, f[4])
        (e === nothing || t === nothing || pk === nothing) && continue
        (f[1] == want && e == n_edges) || continue
        return t, pk
    end
    return nothing
end

"Best-effort: the cache is an optimisation, so a write failure is silent."
function tc_cache_store(input_file, n_edges, tc, peak)
    path = tc_cache_path()
    want = tc_basename(input_file)
    keep = String[]
    if isfile(path)
        for line in eachline(path; keep = true)
            f = split(line)
            !startswith(line, '#') && !isempty(f) && f[1] == want && continue
            push!(keep, line)
        end
    end
    try
        open(path, "w") do f
            print(f, "# tc.x discovered capacities -- safe to delete, it is only a cache.\n",
                  "# <dataset> <edges> <tc> <peak_frontier>\n")
            foreach(l -> print(f, l), keep)
            @printf(f, "%s %d %d %d\n", want, n_edges, tc, peak)
        end
    catch
    end
end

"The probe: run the fixpoint ungraphed; `(tc, peak)`, or nothing if the table overflowed."
function tc_size_probe(ctx::TCContext)
    tc_reset_state(ctx)

    nc = ctx.new_count; ov = ctx.overflow
    peak = 0
    nc[1] = 1
    while nc[1] > 0
        tc_round(ctx)
        @pragma "omp taskwait"
        ov[1] != 0 && return nothing
        nc[1] > peak && (peak = Int(nc[1]))
    end
    return tc_read_u64(ctx.d_result_count), peak
end

tc_cap_from_tc(tc::UInt64) = tc_next_pow2(max((tc * UInt64(TC_LOAD_HEADROOM)) % Int, 4096))

tc_cap_from_peak(peak::Int, result_cap::Int) = min(tc_next_pow2(max(peak * TC_LOAD_HEADROOM, 4096)), result_cap)

"Resolve result_cap / frontier_cap and leave the final buffers allocated (inside the single region)."
function tc_resolve_capacity(ctx::TCContext, input_file, capacity_mult::Int, frontier_slots::Int)
    local tc::UInt64, peak::Int
    if capacity_mult > 0
        ctx.capacity_mult = capacity_mult
        ctx.cap_source = CAP_OVERRIDE
        est = max(ctx.n_edges * capacity_mult, 4096)
        rcap = tc_next_pow2(est)
        fcap = frontier_slots > 0 ? tc_next_pow2(frontier_slots) : 1 << 28
        fcap = min(fcap, rcap)
        tc_alloc_fixpoint(ctx, rcap, fcap, false)
        return
    end

    cached = tc_cache_lookup(input_file, ctx.n_edges)
    if cached !== nothing
        tc, peak = cached
        ctx.cap_source = CAP_CACHED
        ctx.sized_tc = tc; ctx.sized_peak = peak
        rcap = tc_cap_from_tc(tc)
        fcap = frontier_slots > 0 ? tc_next_pow2(frontier_slots) : tc_cap_from_peak(peak, rcap)
        fcap = min(fcap, rcap)
        tc_alloc_fixpoint(ctx, rcap, fcap, false)
        return
    end

    s0 = tc_now()

    nodes = ctx.max_node + 1
    vbound = nodes < 3037000499 ? tc_next_pow2(nodes * nodes) : TC_PROBE_MAX_SLOTS
    floor_ = max(tc_next_pow2(ctx.n_edges * 64), 4096)

    prov = max(min(vbound, TC_PROBE_MAX_SLOTS), floor_)

    @printf(stderr, "# sizing pass: closure size unknown for %s -- probing (untimed, cached\n#              in %s for later runs; pass capacity_mult to skip).\n",
            tc_basename(input_file), tc_cache_path())
    flush(stderr)

    too_small = 0 # largest table already known to be too small
    while true
        pf = min(prov, 1 << 28)
        while prov >= floor_ && !tc_alloc_fixpoint(ctx, prov, pf, true)
            prov >>= 1
            pf = min(prov, 1 << 28)
        end
        if prov < floor_ || prov <= too_small
            @printf(stderr, "ERROR: cannot size %s -- the device cannot hold a table large\n       enough for its transitive closure (largest that fits: %d\n       slots, known too small: %d). Use a larger device, or pass\n       an explicit capacity_mult to bypass the sizing pass.\n",
                    tc_basename(input_file), prov, too_small)
            exit(2)
        end

        probed = tc_size_probe(ctx)
        if probed !== nothing
            tc, peak = probed
            break
        end

        tc_free_fixpoint(ctx)
        too_small = prov
        prov <<= 2
    end
    tc_free_fixpoint(ctx)

    ctx.cap_source = CAP_DISCOVERED
    ctx.sized_tc = tc; ctx.sized_peak = peak

    rcap = tc_cap_from_tc(tc)
    fcap = frontier_slots > 0 ? tc_next_pow2(frontier_slots) : tc_cap_from_peak(peak, rcap)
    fcap = min(fcap, rcap)
    tc_alloc_fixpoint(ctx, rcap, fcap, false)

    ctx.t_sizing = tc_now() - s0
    tc_cache_store(input_file, ctx.n_edges, tc, peak)

    @printf(stderr, "# sizing pass: TC=%d, peak frontier=%d  ->  result_cap=%d, frontier_cap=%d  (%.3f s)\n",
            tc, peak, ctx.result_cap, ctx.frontier_cap, ctx.t_sizing)
    flush(stderr)
end

function tc_teardown(ctx::TCContext)
    dfree(ctx.d_edges); dfree(ctx.d_edge_table); dfree(ctx.d_result_set)
    dfree(ctx.d_frontier); dfree(ctx.d_new_frontier)
    dfree(ctx.d_frontier_size)
    dfree(ctx.d_result_count)

    new_count = ctx.new_count
    if !isempty(new_count)
        @pragma "omp target exit data map(release: new_count)"
        ctx.new_count = Int32[]
    end

    ov = ctx.overflow
    if !isempty(ov)
        @pragma "omp target exit data map(release: ov)"
        ctx.overflow = Int32[]
    end
end

# ---- result output ----

function tc_write_output(host::Vector{UInt64}, n, input_file)
    path = "$(input_file)_$(TC_VERSION)_tc.bin"
    f = try
        open(path, "w")
    catch
        println(stderr, "Cannot open output file ", path)
        return
    end
    for i in 1:n
        s = host[i]
        write(f, (s >> 32) % Int32, (s & 0xffffffff) % Int32)
    end
    close(f)
    @printf("# wrote %d tuples to %s\n", n, path)
end

function tc_dump(host::Vector{UInt64}, n, path)
    f = try
        open(path, "w")
    catch
        println(stderr, "Cannot open dump file ", path)
        return
    end
    for i in 1:n
        @printf(f, "%d %d\n", (host[i] >> 32) % Int32, (host[i] & 0xffffffff) % Int32)
    end
    close(f)
end

"15-column machine row (same schema as the reference tc_benchmark)."
function tc_print_csv(csv, input, iters, tc, total, fileio, h2d, setup, build, compute, compute_min, d2h,
                      peak, repeats, data)
    try
        open(csv, "w") do cf
            @printf(cf, "%s,%d,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.2f,%d,%s\n", TC_VERSION, input,
                    iters, tc, total, fileio, h2d, setup, build, compute, compute_min, d2h, peak, repeats, data)
        end
    catch
    end
end

"Split the per-instance times into record / first replay / steady state."
function tc_timings(t::Vector{Float64})
    n = length(t)
    n <= 0 && return (; round0_s = 0.0, round1_s = 0.0, steady_s = 0.0, steady_sd_s = 0.0, steady_from = 0, steady_n = 0)
    steady_from = n >= 3 ? 2 : (n >= 2 ? 1 : 0)
    steady_s, steady_sd_s = tc_mean_std(@view t[steady_from+1:end])
    return (; round0_s = t[1], round1_s = n >= 2 ? t[2] : 0.0, steady_s, steady_sd_s, steady_from,
            steady_n = n - steady_from)
end

function main(args::Vector{String})
    pos = String[]
    unroll = 1
    i = 1
    while i <= length(args)
        if args[i] == "-u" && i < length(args)
            i += 1
            unroll = parse(Int, args[i])
        elseif length(pos) < 3
            push!(pos, args[i])
        end
        i += 1
    end

    input_file = length(pos) >= 1 ? pos[1] : "MNMGDatalog-reference/data/data_10.bin"
    capacity_mult = length(pos) >= 2 ? parse(Int, pos[2]) : 0 # 0 = auto
    frontier_slots = length(pos) >= 3 ? parse(Int, pos[3]) : 0

    ur = get(ENV, "TC_UNROLL", "")
    isempty(ur) || (unroll = parse(Int, ur))
    unroll < 1 && (unroll = 1)

    warmups = 3
    wu = get(ENV, "TC_WARMUP", "")
    isempty(wu) || (warmups = parse(Int, wu))
    warmups < 0 && (warmups = 0)

    global g_trace = env_flag("TC_TRACE")

    ctx = TCContext()
    tc_setup_input(ctx, input_file)

    rounds::Int = 0
    fixpoint_s::Float64 = 0.0
    times = Float64[]

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            tc_resolve_capacity(ctx, input_file, capacity_mult, frontier_slots)

            tc_reset_state(ctx)
            tc_warmup(ctx, warmups)

            tc_reset_state(ctx)
            f0 = omp_get_wtime()
            rounds = tc_run_fixpoint(ctx, times, unroll)
            fixpoint_s = omp_get_wtime() - f0
        end
    end
    tc_check_overflow(ctx, "result set / frontier", -1)
    tc = tc_read_u64(ctx.d_result_count)

    dfree(ctx.d_frontier); ctx.d_frontier = DevPtr{UInt64}()
    dfree(ctx.d_new_frontier); ctx.d_new_frontier = DevPtr{UInt64}()

    c0 = tc_now()
    cb = max(tc, 1) * sizeof(UInt64)
    d_compact = tc_dcheck(dalloc(UInt64, cb), "compact output", cb)
    d_cnt = tc_dcheck(dalloc(UInt64, sizeof(UInt64)), "compact counter", sizeof(UInt64))
    to_dev(d_cnt, UInt64[0], sizeof(UInt64))
    compact(ctx, d_compact, d_cnt)
    compact_s = tc_now() - c0

    host = Vector{UInt64}(undef, max(tc, 1))
    t0 = tc_now()
    from_dev(host, d_compact, tc * sizeof(UInt64))
    d2h = tc_now() - t0
    dfree(d_compact); dfree(d_cnt)

    fileio = ctx.t_fileio
    if haskey(ENV, "TC_WRITE")
        tw = tc_now()
        tc_write_output(host, tc, input_file)
        fileio += tc_now() - tw
    end

    st = tc_timings(times)
    compute_s = fixpoint_s + compact_s
    total_s = fileio + ctx.t_h2d + ctx.t_setup + compute_s + d2h

    println("MNMGDatalog TC (transitive closure)")
    @printf("  %-11s: %s\n", "backend", "GPU (omp target, device-resident buffers)")
    @printf("  %-11s: %s\n", "exec mode", "asynchronous (tasks)")
    @printf("  %-11s: %s\n", "taskgraph", USE_TASKGRAPH ? "on (record once, replay)" : "off")
    @printf("  %-11s: %s\n", "version", TC_VERSION)
    @printf("  %-11s: %s\n", "input", input_file)
    @printf("  %-11s: %d edges  ->  TC = %d tuples in %d rounds\n", "size", ctx.input_rows, tc, rounds)
    if unroll > 1
        @printf("  %-11s: %d rounds per taskgraph instance (%d instances; the fixpoint may overshoot by up to %d rounds)\n",
                "unroll", unroll, rounds ÷ unroll, unroll - 1)
    end
    @printf("  %-11s: %d grid-stride workers\n", "geometry", ctx.n_workers)
    @printf("  %-11s: %d untimed round%s (ungraphed)\n", "warm-up", warmups, warmups == 1 ? "" : "s")
    @printf("  %-11s: result_cap=%d slots (%.2f GiB), frontier_cap=%d (%.2f GiB each)\n", "capacity",
            ctx.result_cap, ctx.result_cap * sizeof(UInt64) / 1024.0^3,
            ctx.frontier_cap, ctx.frontier_cap * sizeof(UInt64) / 1024.0^3)
    if ctx.cap_source == CAP_OVERRIDE
        @printf("  %-11s  from capacity_mult=%d (reference sizing)\n", "", ctx.capacity_mult)
    else
        @printf("  %-11s  %s: TC=%d, peak frontier=%d\n", "",
                ctx.cap_source == CAP_CACHED ? "cached" : "discovered", ctx.sized_tc, ctx.sized_peak)
    end
    @printf("  %-11s: %.2f MB\n", "peak memory", ctx.peak_mem_mb)

    println("Statistics")
    @printf("  %-27s : %10.3f ms\n", "total time (end-to-end)", total_s * 1000.0)
    @printf("  %-27s : %10.3f ms\n", "  file IO", fileio * 1000.0)
    @printf("  %-27s : %10.3f ms\n", "  H2D transfer", ctx.t_h2d * 1000.0)
    @printf("  %-27s : %10.3f ms\n", "  setup", ctx.t_setup * 1000.0)
    @printf("  %-27s : %10.3f ms\n", "  compute", compute_s * 1000.0)
    @printf("  %-27s : %10.3f ms\n", "  D2H transfer", d2h * 1000.0)
    if ctx.t_sizing > 0.0
        @printf("  %-27s : %10.3f ms   (once per dataset, cached; NOT in the total)\n", "sizing pass",
                ctx.t_sizing * 1000.0)
    end

    graphed = USE_TASKGRAPH
    @printf("  %-27s : %10.3f ms\n", "instance 0" * (graphed ? " (record)" : ""), st.round0_s * 1000.0)
    if length(times) >= 2
        @printf("  %-27s : %10.3f ms\n", "instance 1" * (graphed ? " (1st replay)" : ""), st.round1_s * 1000.0)
    end
    if length(times) >= 3
        @printf("  %-27s : %10.3f ms   (%d instances)\n", "instances $(st.steady_from)..$(length(times) - 1) (avg)",
                st.steady_s * 1000.0, st.steady_n)
        @printf("  %-27s : %10.3f ms\n", "instances $(st.steady_from)..$(length(times) - 1) (stddev)",
                st.steady_sd_s * 1000.0)
    end
    flush(stdout)

    csv = get(ENV, "TC_CSV", "")
    isempty(csv) || tc_print_csv(csv, ctx.input_rows, rounds, tc, total_s, fileio, ctx.t_h2d, ctx.t_setup, 0.0,
                                 compute_s, compute_s, d2h, ctx.peak_mem_mb, 1, input_file)

    dump = get(ENV, "TC_DUMP", "")
    isempty(dump) || tc_dump(host, tc, dump)

    tc_teardown(ctx)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
