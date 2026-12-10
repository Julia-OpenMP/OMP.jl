# jlesc krylov: port of jlesc/openmp/krylov/common/kernels.{h,cpp} (NOASSERTION)
using OMP

"Threads per team of the tiled kernels (`KR_THREADS`)."
const KR_THREADS = parse(Int, get(ENV, "KR_THREADS", "512"))

"`num_teams` of a tiled kernel over the rows `lo:hi` (`KR_LAUNCH`)."
kr_teams(lo::Int, hi::Int) = cld(hi - lo + 1, KR_THREADS)

"C `sqrt`: NaN instead of a `DomainError` for negative arguments, so device code cannot throw."
kr_sqrt(x::Float64) = Base.sqrt_llvm(x)

"Task granularity; tiles and their dependence tokens start at 1-based rows `(t1 - 1) * BS + 1`."
struct Tiling
    n::Int
    T1::Int
    T2::Int
    BS::Int
    SBS::Int
    NTB1::Int
    spmv_deps::Vector{Vector{Int}}  # [(t1 - 1) * T2 + t2]: start rows of the x blocks read by an SpMV sub-block
end

"Number of non-empty SpMV sub-blocks of tile `t1` (at least 1)."
function tiling_nsub(tl::Tiling, t1::Int)
    bbegin = (t1 - 1) * tl.BS
    bend = min(bbegin + tl.BS, tl.n)
    rows = bend > bbegin ? bend - bbegin : 0
    ns = cld(rows, tl.SBS)
    ns > tl.T2 && (ns = tl.T2)
    ns < 1 && (ns = 1)
    return ns
end

function tiling_build_spmv_deps(tl::Tiling, A::SpMatrix)
    BS, SBS, n, NTB1, T2 = tl.BS, tl.SBS, tl.n, tl.NTB1, tl.T2
    stamp = fill(0, NTB1)
    for t1 in 1:NTB1
        bbegin = (t1 - 1) * BS + 1
        bend = min(bbegin + BS - 1, n)
        for t2 in 1:tiling_nsub(tl, t1)
            slot = (t1 - 1) * T2 + t2
            lo = bbegin + (t2 - 1) * SBS
            hi = min(lo + SBS - 1, bend)
            deps = tl.spmv_deps[slot]
            for i in lo:hi, k in A.row_ptr[i]:A.row_ptr[i+1]-1
                b = (A.col_idx[k] - 1) ÷ BS
                (b < 0 || b >= NTB1 || stamp[b+1] == slot) && continue
                stamp[b+1] = slot
                push!(deps, b * BS + 1)
            end
        end
    end
end

function tiling_init(A::SpMatrix, T1::Int, T2::Int)
    n = A.n
    BS = cld(n, T1)
    NTB1 = cld(n, BS)
    tl = Tiling(n, T1, T2, BS, cld(BS, T2), NTB1, [Int[] for _ in 1:NTB1*T2])
    tiling_build_spmv_deps(tl, A)
    return tl
end

"y = A*x; sub-block `(t1, t2)` declares `out` on its own start row `y[lo]`."
function task_spmv(row_ptr::Vector{Int32}, col_idx::Vector{Int32}, val::Vector{Float64},
                   x::AbstractVector{Float64}, y::AbstractVector{Float64}, tl::Tiling)
    n, BS, SBS, NTB1, T2 = tl.n, tl.BS, tl.SBS, tl.NTB1, tl.T2
    for t1 in 1:NTB1
        bbegin = (t1 - 1) * BS + 1
        bend = min(bbegin + BS - 1, n)
        for t2 in 1:tiling_nsub(tl, t1)
            lo = bbegin + (t2 - 1) * SBS
            hi = min(lo + SBS - 1, bend)
            d = tl.spmv_deps[(t1-1)*T2+t2]
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(iterator(j = 1:length(d)), in: x[d[j]]) depend(out: y[lo]) map(present: x, y, val, col_idx, row_ptr) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
                @inbounds begin
                    s = 0.0
                    for k in row_ptr[i]:row_ptr[i+1]-1
                        s += val[k] * x[col_idx[k]]
                    end
                    y[i] = s
                end
            end
        end
    end
end

"y = x"
function task_copy(tl::Tiling, x::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: x[lo]) depend(out: y[lo]) map(present: x, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = x[i]
        end
    end
end

"y = d .* x"
function task_vmul(tl::Tiling, d::AbstractVector{Float64}, x::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: d[lo], x[lo]) depend(out: y[lo]) map(present: d, x, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = d[i] * x[i]
        end
    end
end

"y = s * y"
function task_scal(tl::Tiling, s::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: s[1]) depend(inout: y[lo]) map(present: s, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = s[1] * y[i]
        end
    end
end

"y = s * x"
function task_scal_copy(tl::Tiling, s::AbstractVector{Float64}, x::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: s[1], x[lo]) depend(out: y[lo]) map(present: s, x, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = s[1] * x[i]
        end
    end
end

"y += sign * s * x"
function task_axpy(tl::Tiling, s::AbstractVector{Float64}, sign::Float64, x::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: s[1], x[lo]) depend(inout: y[lo]) map(present: s, x, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] += sign * s[1] * x[i]
        end
    end
end

"y = x + s * y"
function task_xpby(tl::Tiling, x::AbstractVector{Float64}, s::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS = tl.n, tl.BS
    for lo in 1:BS:n
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: x[lo], s[1]) depend(inout: y[lo]) map(present: x, s, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = x[i] + s[1] * y[i]
        end
    end
end

function gpu_dot_zero(tl::Tiling, part::Vector{Float64})
    NTB1 = tl.NTB1
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(iterator(t1 = 1:NTB1), out: part[t1]) map(present: part)" begin
        for t1 in 1:NTB1
            @inbounds part[t1] = 0.0
        end
    end
end

function gpu_dot_finalize(tl::Tiling, part::Vector{Float64}, result::AbstractVector{Float64})
    NTB1 = tl.NTB1
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(iterator(t1 = 1:NTB1), in: part[t1]) depend(out: result[1]) map(present: part, result)" begin
        s = 0.0
        for t1 in 1:NTB1
            @inbounds s += part[t1]
        end
        @inbounds result[1] = s
    end
end

# C reduces into the device element: `target teams distribute parallel for reduction(+: part[t1])`.
# OMP.jl reduction list items must be variables, so each team reduces into its own `s` and adds
# it atomically, in a 1-thread parallel region since atomic is not teams-nestable.

"result = <a, b>: T1 partial dots into `part` + a finalize (one zero + reduction if NTB1 == 1)."
function task_dot(tl::Tiling, a::AbstractVector{Float64}, b::AbstractVector{Float64},
                  part::Vector{Float64}, result::AbstractVector{Float64})
    n, BS, NTB1 = tl.n, tl.BS, tl.NTB1
    if NTB1 == 1
        @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(out: result[1]) map(present: result)" begin
            @inbounds result[1] = 0.0
        end
        @pragma "omp target teams replayable(USE_TASKGRAPH) nowait depend(in: a[1], b[1]) depend(inout: result[1]) map(present: a, b, result)" begin
            s = 0.0
            @pragma "omp distribute parallel for reduction(+: s)" for i in 1:n
                @inbounds s += a[i] * b[i]
            end
            @pragma "omp parallel num_threads(1)" begin
                @pragma "omp atomic" result[1] += s
            end
        end
        return
    end
    gpu_dot_zero(tl, part)
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        @pragma "omp target teams replayable(USE_TASKGRAPH) nowait depend(in: a[lo], b[lo]) depend(inout: part[t1]) map(present: a, b, part[t1:t1])" begin
            s = 0.0
            @pragma "omp distribute parallel for reduction(+: s)" for i in lo:hi
                @inbounds s += a[i] * b[i]
            end
            @pragma "omp parallel num_threads(1)" begin
                @pragma "omp atomic" part[t1] += s
            end
        end
    end
    gpu_dot_finalize(tl, part, result)
end

# Variants consuming a fresh SpMV output `ys`: tile t1 joins the `out` tokens of all its
# sub-blocks, ys[lo + k * SBS] for k in 0:tiling_nsub(tl, t1)-1.

"y = ys"
function task_copy_spmv(tl::Tiling, ys::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS, SBS, NTB1 = tl.n, tl.BS, tl.SBS, tl.NTB1
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        ns = tiling_nsub(tl, t1)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(iterator(k = 0:ns-1), in: ys[lo + k * SBS]) depend(out: y[lo]) map(present: ys, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = ys[i]
        end
    end
end

"y = d .* ys"
function task_vmul_spmv(tl::Tiling, d::AbstractVector{Float64}, ys::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS, SBS, NTB1 = tl.n, tl.BS, tl.SBS, tl.NTB1
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        ns = tiling_nsub(tl, t1)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: d[lo]) depend(iterator(k = 0:ns-1), in: ys[lo + k * SBS]) depend(out: y[lo]) map(present: d, ys, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = d[i] * ys[i]
        end
    end
end

"y += sign * s * ys"
function task_axpy_spmv(tl::Tiling, s::AbstractVector{Float64}, sign::Float64, ys::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS, SBS, NTB1 = tl.n, tl.BS, tl.SBS, tl.NTB1
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        ns = tiling_nsub(tl, t1)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: s[1]) depend(iterator(k = 0:ns-1), in: ys[lo + k * SBS]) depend(inout: y[lo]) map(present: s, ys, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] += sign * s[1] * ys[i]
        end
    end
end

"y = ys + s * y"
function task_xpby_spmv(tl::Tiling, ys::AbstractVector{Float64}, s::AbstractVector{Float64}, y::AbstractVector{Float64})
    n, BS, SBS, NTB1 = tl.n, tl.BS, tl.SBS, tl.NTB1
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        ns = tiling_nsub(tl, t1)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait depend(in: s[1]) depend(iterator(k = 0:ns-1), in: ys[lo + k * SBS]) depend(inout: y[lo]) map(present: ys, s, y) num_teams(kr_teams(lo, hi)) thread_limit(KR_THREADS)" for i in lo:hi
            @inbounds y[i] = ys[i] + s[1] * y[i]
        end
    end
end

"result = <a, ys>"
function task_dot_spmv(tl::Tiling, a::AbstractVector{Float64}, ys::AbstractVector{Float64},
                       part::Vector{Float64}, result::AbstractVector{Float64})
    n, BS, SBS, NTB1 = tl.n, tl.BS, tl.SBS, tl.NTB1
    if NTB1 == 1
        ns = tiling_nsub(tl, 1)
        @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(out: result[1]) map(present: result)" begin
            @inbounds result[1] = 0.0
        end
        @pragma "omp target teams replayable(USE_TASKGRAPH) nowait depend(in: a[1]) depend(iterator(k = 0:ns-1), in: ys[1 + k * SBS]) depend(inout: result[1]) map(present: a, ys, result)" begin
            s = 0.0
            @pragma "omp distribute parallel for reduction(+: s)" for i in 1:n
                @inbounds s += a[i] * ys[i]
            end
            @pragma "omp parallel num_threads(1)" begin
                @pragma "omp atomic" result[1] += s
            end
        end
        return
    end
    gpu_dot_zero(tl, part)
    for t1 in 1:NTB1
        lo = (t1 - 1) * BS + 1
        hi = min(lo + BS - 1, n)
        ns = tiling_nsub(tl, t1)
        @pragma "omp target teams replayable(USE_TASKGRAPH) nowait depend(in: a[lo]) depend(iterator(k = 0:ns-1), in: ys[lo + k * SBS]) depend(inout: part[t1]) map(present: a, ys, part[t1:t1])" begin
            s = 0.0
            @pragma "omp distribute parallel for reduction(+: s)" for i in lo:hi
                @inbounds s += a[i] * ys[i]
            end
            @pragma "omp parallel num_threads(1)" begin
                @pragma "omp atomic" part[t1] += s
            end
        end
    end
    gpu_dot_finalize(tl, part, result)
end

"c = a / b"
function task_scalar_div(a::AbstractVector{Float64}, b::AbstractVector{Float64}, c::AbstractVector{Float64})
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(in: a[1], b[1]) depend(out: c[1]) map(present: a, b, c)" begin
        @inbounds c[1] = a[1] / b[1]
    end
end

"b = a"
function task_scalar_copy(a::AbstractVector{Float64}, b::AbstractVector{Float64})
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(in: a[1]) depend(out: b[1]) map(present: a, b)" begin
        @inbounds b[1] = a[1]
    end
end
