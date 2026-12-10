# jlesc krylov minres: port of jlesc/openmp/krylov/minres/minres.cpp (NOASSERTION)
include(joinpath(@__DIR__, "..", "common", "driver.jl"))

const MAX_ITER = 50

const GAMMA_FLOOR = 1e-300

function minres_solve(A::SpMatrix, b::Vector{Float64}, x::Vector{Float64}, prm::KrylovParams, st::KrylovStats)
    max_iter, unroll, print_dbg = prm.iters, prm.unroll, prm.print_dbg
    n, row_ptr, col_idx, val = A.n, A.row_ptr, A.col_idx, A.val

    tl = tiling_init(A, prm.T1, prm.T2)

    v = Vector{Float64}(undef, n)
    Av = Vector{Float64}(undef, n)
    y = Vector{Float64}(undef, n)
    r1 = Vector{Float64}(undef, n)
    r2 = Vector{Float64}(undef, n)
    wcur = Vector{Float64}(undef, n)
    wm1 = Vector{Float64}(undef, n)
    wm2 = Vector{Float64}(undef, n)
    inv = Vector{Float64}(undef, n)

    beta = Vector{Float64}(undef, 1)
    oldb = Vector{Float64}(undef, 1)
    dbar = Vector{Float64}(undef, 1)
    eps = Vector{Float64}(undef, 1)
    cs = Vector{Float64}(undef, 1)
    sn = Vector{Float64}(undef, 1)
    phibar = Vector{Float64}(undef, 1)
    inv_beta = Vector{Float64}(undef, 1)
    bob = Vector{Float64}(undef, 1)
    vy = Vector{Float64}(undef, 1)
    alpha = Vector{Float64}(undef, 1)
    delta = Vector{Float64}(undef, 1)
    aob = Vector{Float64}(undef, 1)
    r2v = Vector{Float64}(undef, 1)
    phi = Vector{Float64}(undef, 1)
    gamma_inv = Vector{Float64}(undef, 1)

    part_vy = Vector{Float64}(undef, tl.NTB1)
    part_r2v = Vector{Float64}(undef, tl.NTB1)

    spmat_extract_diagonal(A, inv)
    for i in 1:n
        inv[i] = 1.0 / inv[i]
    end
    for i in 1:n
        x[i] = 0.0
        r1[i] = b[i]
        r2[i] = b[i]
        v[i] = inv[i] * b[i]
        wm1[i] = 0.0
        wm2[i] = 0.0
    end

    @pragma "omp target enter data map(to: row_ptr, col_idx, val, inv, x, r1, r2, v, wm1, wm2) map(alloc: Av, y, wcur, beta, oldb, dbar, eps, cs, sn, phibar, inv_beta, bob, vy, alpha, delta, aob, r2v, phi, gamma_inv, part_vy, part_r2v)"

    t0 = omp_get_wtime()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            task_dot(tl, r1, v, part_vy, beta)
            @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(inout: beta[1]) depend(out: phibar[1], cs[1], sn[1], dbar[1], eps[1], oldb[1]) map(present: beta, phibar, cs, sn, dbar, eps, oldb)" begin
                @inbounds begin
                    beta[1] = kr_sqrt(beta[1])
                    phibar[1] = beta[1]
                    cs[1] = -1.0
                    sn[1] = 0.0
                    dbar[1] = 0.0
                    eps[1] = 0.0
                    oldb[1] = 0.0
                end
            end
            @pragma "omp taskwait"

            prev_ts = Ref(omp_get_wtime())

            cond(done) = done < max_iter
            function epilogue(inst, done)
                if print_dbg
                    if INSTANCE_DRAINED
                        @pragma "omp target update from(phibar) depend(inout: phibar[1])"
                    else
                        @pragma "omp target update from(phibar) nowait depend(inout: phibar[1])"
                    end
                end
                if INSTANCE_DRAINED
                    krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> abs(phibar[1]))
                else
                    @pragma "omp task replayable(USE_TASKGRAPH) default(none) firstprivate(inst, unroll, phibar, print_dbg, st) shared(prev_ts) depend(in: phibar[1])" begin
                        krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> abs(phibar[1]))
                    end
                end
            end

            taskgraph_loop(unroll, cond, epilogue) do
                @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(in: beta[1], oldb[1]) depend(out: inv_beta[1], bob[1]) map(present: beta, oldb, inv_beta, bob)" begin
                    @inbounds begin
                        inv_beta[1] = 1.0 / beta[1]
                        bob[1] = oldb[1] == 0.0 ? 0.0 : beta[1] / oldb[1]
                    end
                end

                task_spmv(row_ptr, col_idx, val, v, Av, tl)
                task_copy_spmv(tl, Av, y)
                task_scal(tl, inv_beta, y)
                task_axpy(tl, bob, -1.0, r1, y)
                task_dot(tl, v, y, part_vy, vy)

                @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(in: vy[1], beta[1], cs[1], sn[1], dbar[1]) depend(out: alpha[1], delta[1], aob[1]) map(present: vy, beta, cs, sn, dbar, alpha, delta, aob)" begin
                    @inbounds begin
                        alpha[1] = vy[1] / beta[1]
                        delta[1] = cs[1] * dbar[1] + sn[1] * alpha[1]
                        aob[1] = alpha[1] / beta[1]
                    end
                end
                task_axpy(tl, aob, -1.0, r2, y)

                task_scal_copy(tl, inv_beta, v, wcur)
                task_axpy(tl, delta, -1.0, wm1, wcur)
                task_axpy(tl, eps, -1.0, wm2, wcur)

                task_copy(tl, r2, r1)
                task_copy(tl, y, r2)
                task_vmul(tl, inv, r2, v)
                task_dot(tl, r2, v, part_r2v, r2v)

                @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(in: r2v[1], alpha[1]) depend(inout: beta[1], cs[1], sn[1], dbar[1], phibar[1]) depend(out: oldb[1], eps[1], phi[1], gamma_inv[1]) map(present: r2v, alpha, beta, cs, sn, dbar, phibar, oldb, eps, phi, gamma_inv)" begin
                    @inbounds begin
                        b_new = kr_sqrt(r2v[1])
                        gbar = sn[1] * dbar[1] - cs[1] * alpha[1]
                        eps_n = sn[1] * b_new
                        dbar_n = -cs[1] * b_new
                        g = kr_sqrt(gbar * gbar + b_new * b_new)
                        g < GAMMA_FLOOR && (g = GAMMA_FLOOR)
                        cs_n = gbar / g
                        sn_n = b_new / g
                        phi[1] = cs_n * phibar[1]
                        pb_n = sn_n * phibar[1]
                        oldb[1] = beta[1]
                        beta[1] = b_new
                        eps[1] = eps_n
                        dbar[1] = dbar_n
                        cs[1] = cs_n
                        sn[1] = sn_n
                        phibar[1] = pb_n
                        gamma_inv[1] = 1.0 / g
                    end
                end

                task_scal(tl, gamma_inv, wcur)
                task_axpy(tl, phi, +1.0, wcur, x)
                task_copy(tl, wm1, wm2)
                task_copy(tl, wcur, wm1)
            end

            @pragma "omp taskwait"
        end
    end

    t1 = omp_get_wtime()

    @pragma "omp target exit data map(from: x) map(release: row_ptr, col_idx, val, inv, r1, r2, v, Av, y, wcur, wm1, wm2, beta, oldb, dbar, eps, cs, sn, phibar, inv_beta, bob, vy, alpha, delta, aob, r2v, phi, gamma_inv, part_vy, part_r2v)"

    st.total_s = t1 - t0
end

function minres_flops(A::SpMatrix, prm::KrylovParams)
    n, nnz = Float64(A.n), Float64(A.nnz)
    setup = KR_FLOP_DOT(n)
    per_iter = KR_FLOP_SPMV(nnz) + 2.0 * KR_FLOP_DOT(n) + 5.0 * KR_FLOP_AXPY(n) + KR_FLOP_VMUL(n) +
               2.0 * KR_FLOP_SCAL(n) + KR_FLOP_SCAL(n)
    return setup + prm.iters * per_iter
end

const krylov_descriptor = KrylovDescriptor("MINRES", KR_STENCIL_SHIFT, OPT_STENCIL | OPT_SHIFT, false, MAX_ITER, 0,
                                           minres_solve, minres_flops)

main(args::Vector{String}) = krylov_main(args, krylov_descriptor)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
