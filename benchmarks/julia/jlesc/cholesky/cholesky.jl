# jlesc cholesky: port of jlesc/openmp/cholesky/main.c (USE_TARGET=1) (no license stated)
using OMP, Printf
include(joinpath(@__DIR__, "kernels.jl"))

const DEFAULT_NT = 8
const DEFAULT_TS = 256
const DEFAULT_REPS = 1
const RAND_MAX = 2147483647 # glibc

"0-based offset of tile (i, j) in the row-major-of-tiles buffer (BLK_ADDR)."
blk(i, j, nt, ts) = (i * nt + j) * ts * ts

function init_spd_matrix(A::Vector{Float64}, nt::Int, ts::Int)
    N = nt * ts
    G = Vector{Float64}(undef, N * N)
    for i in 1:N*N
        G[i] = ccall(:rand, Cint, ()) / RAND_MAX
    end
    @inbounds for i in 0:N-1
        for j in 0:i-1
            val = 0.5 * (G[i*N+j+1] + G[j*N+i+1])
            G[i*N+j+1] = val
            G[j*N+i+1] = val
        end
        G[i*N+i+1] += N * 20.0
    end
    @inbounds for i in 0:nt-1, j in 0:nt-1
        tile = blk(i, j, nt, ts)
        for m in 0:ts-1, n in 0:ts-1
            A[tile+m*ts+n+1] = G[(i*ts+m)*N+(j*ts+n)+1]
        end
    end
end

function cholesky_seq(A::Vector{Float64}, nt::Int, ts::Int)
    @inbounds for k in 0:nt-1
        kk = blk(k, k, nt, ts)
        for i in 0:ts-1
            for j in 0:i-1
                s = 0.0
                for m in 0:j-1
                    s += A[kk+i*ts+m+1] * A[kk+j*ts+m+1]
                end
                A[kk+i*ts+j+1] = (A[kk+i*ts+j+1] - s) / A[kk+j*ts+j+1]
            end
            s = 0.0
            for m in 0:i-1
                s += A[kk+i*ts+m+1] * A[kk+i*ts+m+1]
            end
            A[kk+i*ts+i+1] = sqrt(A[kk+i*ts+i+1] - s)
        end
        for i in k+1:nt-1
            ik = blk(i, k, nt, ts)
            for m in 0:ts-1, n in 0:ts-1
                s = 0.0
                for p in 0:n-1
                    s += A[ik+m*ts+p+1] * A[kk+n*ts+p+1]
                end
                A[ik+m*ts+n+1] = (A[ik+m*ts+n+1] - s) / A[kk+n*ts+n+1]
            end
        end
        for i in k+1:nt-1
            ik = blk(i, k, nt, ts)
            ii = blk(i, i, nt, ts)
            for m in 0:ts-1, n in 0:m
                s = 0.0
                for p in 0:ts-1
                    s += A[ik+m*ts+p+1] * A[ik+n*ts+p+1]
                end
                A[ii+m*ts+n+1] -= s
            end
            for j in k+1:i-1
                jk = blk(j, k, nt, ts)
                ij = blk(i, j, nt, ts)
                for m in 0:ts-1, n in 0:ts-1
                    s = 0.0
                    for p in 0:ts-1
                        s += A[ik+m*ts+p+1] * A[jk+n*ts+p+1]
                    end
                    A[ij+m*ts+n+1] -= s
                end
            end
        end
    end
end

"Max abs difference on the lower triangle of tiles."
function lower_triangle_maxdiff(A::Vector{Float64}, R::Vector{Float64}, nt::Int, ts::Int)
    maxd = 0.0
    @inbounds for i in 0:nt-1, j in 0:i
        t = blk(i, j, nt, ts)
        for e in 1:ts*ts
            d = abs(A[t+e] - R[t+e])
            d > maxd && (maxd = d)
        end
    end
    return maxd
end

function main(args::Vector{String})
    if length(args) > 0 && args[1] in ("-h", "--help")
        @printf("usage: %s [nt] [ts] [reps] [check]\n", PROGRAM_FILE)
        @printf("  nt    number of tiles per dimension (default %d)\n", DEFAULT_NT)
        @printf("  ts    tile size                     (default %d)\n", DEFAULT_TS)
        @printf("  reps  factorizations to run         (default %d)\n", DEFAULT_REPS)
        @printf("  check 1 = verify vs sequential ref  (default 0)\n")
        return
    end

    nt = length(args) > 0 ? parse(Int, args[1]) : DEFAULT_NT
    ts = length(args) > 1 ? parse(Int, args[2]) : DEFAULT_TS
    reps = length(args) > 2 ? parse(Int, args[3]) : DEFAULT_REPS
    check = length(args) > 3 ? parse(Int, args[4]) : 0

    if nt <= 0 || ts <= 0 || reps <= 0
        println(stderr, "error: nt, ts and reps must be positive integers")
        exit(1)
    end

    ntiles = nt * nt
    total = ntiles * ts * ts

    A = Vector{Float64}(undef, total)
    A_org = Vector{Float64}(undef, total)
    deps = zeros(UInt8, ntiles)

    ccall(:srand, Cvoid, (Cuint,), 2024)
    init_spd_matrix(A_org, nt, ts)

    @printf("Cholesky  backend=%s  nt=%d  ts=%d  N=%d  reps=%d\n", "GPU target tasks", nt, ts, nt * ts, reps)

    rep_ms = Vector{Float64}(undef, reps)

    @pragma "omp target enter data map(alloc: A)"

    t_total0 = omp_get_wtime()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for rep in 1:reps
                copyto!(A, A_org)

                t0 = omp_get_wtime()

                for i in 0:nt-1, j in 0:i
                    tile = blk(i, j, nt, ts)
                    dep = i * nt + j + 1
                    @pragma "omp target update to(A[tile+1:tile+ts*ts]) nowait depend(out: deps[dep])"
                end

                for k in 0:nt-1
                    kk = blk(k, k, nt, ts)
                    dkk = k * nt + k + 1
                    cholesky_potrf(A, kk, ts, deps, dkk)

                    for i in k+1:nt-1
                        cholesky_trsm(A, kk, blk(i, k, nt, ts), ts, deps, dkk, i * nt + k + 1)
                    end

                    for i in k+1:nt-1
                        ik = blk(i, k, nt, ts)
                        dik = i * nt + k + 1
                        cholesky_syrk(A, ik, blk(i, i, nt, ts), ts, deps, dik, i * nt + i + 1)

                        for j in k+1:i-1
                            cholesky_gemm(A, ik, blk(j, k, nt, ts), blk(i, j, nt, ts), ts, deps,
                                          dik, j * nt + k + 1, i * nt + j + 1)
                        end
                    end
                end

                for i in 0:nt-1, j in 0:i
                    tile = blk(i, j, nt, ts)
                    dep = i * nt + j + 1
                    @pragma "omp target update from(A[tile+1:tile+ts*ts]) nowait depend(in: deps[dep])"
                end

                @pragma "omp taskwait"
                t1 = omp_get_wtime()
                rep_ms[rep] = (t1 - t0) * 1000.0
            end
        end
    end

    t_total1 = omp_get_wtime()

    @pragma "omp target exit data map(release: A)"

    Nd = Float64(nt) * Float64(ts)
    flops = Nd * Nd * Nd / 3.0

    lo = reps > 1 ? 1 : 0 # drop rep 0 (warmup)
    cnt = reps - lo
    mean = 0.0
    for r in lo+1:reps
        mean += rep_ms[r]
    end
    cnt > 0 && (mean /= cnt)
    var = 0.0
    for r in lo+1:reps
        d = rep_ms[r] - mean
        var += d * d
    end
    stddev = cnt > 1 ? sqrt(var / (cnt - 1)) : 0.0
    gflops = mean > 0.0 ? flops / (mean * 1.0e-3) / 1.0e9 : 0.0

    @printf("total solve time     : %10.6f s\n", t_total1 - t_total0)
    @printf("theoretical flops    : %.6e\n", flops)
    @printf("performance          : %10.3f GFLOP/s\n", gflops)
    for r in 0:reps-1
        @printf("  rep %3d            : %10.3f ms\n", r, rep_ms[r+1])
    end
    @printf("repetitions (avg)    : %10.3f ms\n", mean)
    @printf("repetitions (stddev) : %10.3f ms\n", stddev)

    if check != 0
        ref = copy(A_org)
        cholesky_seq(ref, nt, ts)
        maxd = lower_triangle_maxdiff(A, ref, nt, ts)
        @printf("max |A - ref| (lower) = %.3e  ->  %s\n", maxd, maxd < 1e-6 ? "OK" : "MISMATCH")
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
