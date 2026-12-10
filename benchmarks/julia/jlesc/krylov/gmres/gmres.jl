# jlesc krylov gmres: port of jlesc/openmp/krylov/gmres/gmres.cpp (NOASSERTION)
include(joinpath(@__DIR__, "..", "common", "driver.jl"))

const RESTARTS = 10
const RESTART_M = 30

"Solves min ||beta*e1 - H y|| for the (m+1) x m Hessenberg `H` (overwritten); returns |g[m+1]|."
function gmres_least_squares(H::Matrix{Float64}, m::Int, beta::Float64, y::Vector{Float64})
    g = zeros(m + 1)
    cs = Vector{Float64}(undef, m)
    sn = Vector{Float64}(undef, m)
    g[1] = beta

    for j in 1:m
        for i in 1:j-1
            h1, h2 = H[i, j], H[i+1, j]
            H[i, j] = cs[i] * h1 + sn[i] * h2
            H[i+1, j] = -sn[i] * h1 + cs[i] * h2
        end
        a, bb = H[j, j], H[j+1, j]
        d = hypot(a, bb)
        if d == 0.0
            cs[j], sn[j] = 1.0, 0.0
        else
            cs[j], sn[j] = a / d, bb / d
        end
        H[j, j] = cs[j] * a + sn[j] * bb
        H[j+1, j] = 0.0
        g1, g2 = g[j], g[j+1]
        g[j] = cs[j] * g1 + sn[j] * g2
        g[j+1] = -sn[j] * g1 + cs[j] * g2
    end

    for i in m:-1:1
        s = g[i]
        for k in i+1:m
            s -= H[i, k] * y[k]
        end
        rii = H[i, i]
        y[i] = rii != 0.0 ? s / rii : 0.0
    end
    return abs(g[m+1])
end

function gmres_solve(A::SpMatrix, b::Vector{Float64}, x::Vector{Float64}, prm::KrylovParams, st::KrylovStats)
    nrestart, unroll, m, print_dbg = prm.iters, prm.unroll, prm.m, prm.print_dbg
    n, row_ptr, col_idx, val = A.n, A.row_ptr, A.col_idx, A.val
    ld = m + 1

    tl = tiling_init(A, prm.T1, prm.T2)

    # basis vector j is the column V[:, j] (C Vd + (j - 1) * n); kernels get views of it
    V = Matrix{Float64}(undef, n, m + 1)
    w = Vector{Float64}(undef, n)
    q = Vector{Float64}(undef, n)
    res = Vector{Float64}(undef, n)
    bd = Vector{Float64}(undef, n)
    inv = Vector{Float64}(undef, n)

    H = Matrix{Float64}(undef, ld, m)
    y = Vector{Float64}(undef, m)
    one_ = Vector{Float64}(undef, 1)
    beta = Vector{Float64}(undef, 1)
    ibeta = Vector{Float64}(undef, 1)
    hh = Vector{Float64}(undef, 1)
    ih = Vector{Float64}(undef, 1)
    part = Vector{Float64}(undef, tl.NTB1)
    Hhost = Matrix{Float64}(undef, ld, m)

    spmat_extract_diagonal(A, inv)
    for i in 1:n
        inv[i] = 1.0 / inv[i]
    end
    for i in 1:n
        x[i] = 0.0
        bd[i] = b[i]
    end
    fill!(H, 0.0)
    one_[1] = 1.0

    @pragma "omp target enter data map(to: row_ptr, col_idx, val, inv, x, bd, H, one_) map(alloc: V, w, q, res, y, beta, ibeta, hh, ih, part)"

    t0 = omp_get_wtime()
    prev_ts = Ref(t0)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            cond(done) = done < nrestart
            function epilogue(inst, done)
                @pragma "omp taskwait"
                @pragma "omp target update from(H) from(beta)"

                copyto!(Hhost, H)
                resid = gmres_least_squares(Hhost, m, beta[1], y)
                @pragma "omp target update to(y)"

                for i in 1:m
                    task_axpy(tl, view(y, i:i), +1.0, view(V, :, i), x)
                end
                @pragma "omp taskwait"

                now = omp_get_wtime()
                st.iter_ms[inst+1] = (now - prev_ts[]) * 1000.0
                print_dbg && @printf("  restart %4d   residual = %.6e   exec = %8.3f ms\n", inst, resid, st.iter_ms[inst+1])
                prev_ts[] = now
            end

            taskgraph_loop(unroll, cond, epilogue) do
                task_spmv(row_ptr, col_idx, val, x, w, tl)
                task_copy(tl, bd, res)
                task_axpy_spmv(tl, one_, -1.0, w, res)
                task_vmul(tl, inv, res, q)
                task_dot(tl, q, q, part, beta)
                @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) map(present: beta, ibeta)" begin
                    @inbounds begin
                        beta[1] = kr_sqrt(beta[1])
                        ibeta[1] = 1.0 / beta[1]
                    end
                end
                task_scal_copy(tl, ibeta, q, view(V, :, 1))

                for j in 1:m
                    Vj = view(V, :, j)
                    task_spmv(row_ptr, col_idx, val, Vj, w, tl)
                    task_vmul_spmv(tl, inv, w, q)
                    for i in 1:j
                        Vi = view(V, :, i)
                        Hij = view(H, i:i, j)
                        task_dot(tl, Vi, q, part, Hij)
                        task_axpy(tl, Hij, -1.0, Vi, q)
                    end
                    task_dot(tl, q, q, part, hh)
                    @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) firstprivate(j) depend(in: hh[1]) depend(out: ih[1], H[j + 1, j]) map(present: hh, ih, H)" begin
                        @inbounds begin
                            hn = kr_sqrt(hh[1])
                            H[j+1, j] = hn
                            ih[1] = hn != 0.0 ? 1.0 / hn : 0.0
                        end
                    end
                    j < m && task_scal_copy(tl, ih, q, view(V, :, j + 1))
                end
            end
        end
    end

    t1 = omp_get_wtime()

    @pragma "omp target exit data map(from: x) map(release: row_ptr, col_idx, val, inv, bd, V, w, q, res, H, y, one_, beta, ibeta, hh, ih, part)"

    st.total_s = t1 - t0
end

function gmres_flops(A::SpMatrix, prm::KrylovParams)
    n, nnz = Float64(A.n), Float64(A.nnz)
    m = prm.m
    per_restart = KR_FLOP_SPMV(nnz) + KR_FLOP_AXPY(n) + KR_FLOP_VMUL(n) + KR_FLOP_DOT(n) + KR_FLOP_SCAL(n)
    for j in 0:m-1
        per_restart += KR_FLOP_SPMV(nnz) + KR_FLOP_VMUL(n) + KR_FLOP_DOT(n)
        per_restart += (j + 1) * (KR_FLOP_DOT(n) + KR_FLOP_AXPY(n))
        j < m - 1 && (per_restart += KR_FLOP_SCAL(n))
    end
    per_restart += m * KR_FLOP_AXPY(n)
    return prm.iters * per_restart
end

const krylov_descriptor =
    KrylovDescriptor("GMRES", KR_CONVDIFF, OPT_CONV | OPT_MEM, true, RESTARTS, RESTART_M, gmres_solve, gmres_flops)

main(args::Vector{String}) = krylov_main(args, krylov_descriptor)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
