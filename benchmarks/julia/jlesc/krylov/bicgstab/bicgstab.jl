# jlesc krylov bicgstab: port of jlesc/openmp/krylov/bicgstab/bicgstab.cpp (NOASSERTION)
include(joinpath(@__DIR__, "..", "common", "driver.jl"))

const MAX_ITER = 50

function bicgstab_solve(A::SpMatrix, b::Vector{Float64}, x::Vector{Float64}, prm::KrylovParams, st::KrylovStats)
    max_iter, unroll, print_dbg = prm.iters, prm.unroll, prm.print_dbg
    n, row_ptr, col_idx, val = A.n, A.row_ptr, A.col_idx, A.val

    tl = tiling_init(A, prm.T1, prm.T2)

    r = Vector{Float64}(undef, n)
    c = Vector{Float64}(undef, n)
    p = Vector{Float64}(undef, n)
    q = Vector{Float64}(undef, n)
    v = Vector{Float64}(undef, n)
    s = Vector{Float64}(undef, n)
    d = Vector{Float64}(undef, n)
    t = Vector{Float64}(undef, n)
    inv = Vector{Float64}(undef, n)

    rho = Vector{Float64}(undef, 1)
    next_rho = Vector{Float64}(undef, 1)
    cv = Vector{Float64}(undef, 1)
    ts = Vector{Float64}(undef, 1)
    tt = Vector{Float64}(undef, 1)
    alpha = Vector{Float64}(undef, 1)
    omega = Vector{Float64}(undef, 1)
    beta = Vector{Float64}(undef, 1)
    rr = Vector{Float64}(undef, 1)

    part_cv = Vector{Float64}(undef, tl.NTB1)
    part_ts = Vector{Float64}(undef, tl.NTB1)
    part_tt = Vector{Float64}(undef, tl.NTB1)
    part_nr = Vector{Float64}(undef, tl.NTB1)
    part_rr = Vector{Float64}(undef, tl.NTB1)

    spmat_extract_diagonal(A, inv)
    for i in 1:n
        inv[i] = 1.0 / inv[i]
    end
    for i in 1:n
        x[i] = 0.0
        r[i] = b[i]
    end

    @pragma "omp target enter data map(to: row_ptr, col_idx, val, inv, x, r) map(alloc: c, p, q, v, s, d, t, rho, next_rho, cv, ts, tt, alpha, omega, beta, rr, part_cv, part_ts, part_tt, part_nr, part_rr)"

    t0 = omp_get_wtime()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            task_copy(tl, r, c)
            task_copy(tl, r, p)
            task_dot(tl, c, r, part_nr, next_rho)
            @pragma "omp taskwait"

            prev_ts = Ref(omp_get_wtime())

            cond(done) = done < max_iter
            function epilogue(inst, done)
                if print_dbg
                    if INSTANCE_DRAINED
                        @pragma "omp target update from(rr) depend(inout: rr[1])"
                    else
                        @pragma "omp target update from(rr) nowait depend(inout: rr[1])"
                    end
                end
                if INSTANCE_DRAINED
                    krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(abs(rr[1])))
                else
                    @pragma "omp task replayable(USE_TASKGRAPH) default(none) firstprivate(inst, unroll, rr, print_dbg, st) shared(prev_ts) depend(in: rr[1])" begin
                        krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(abs(rr[1])))
                    end
                end
            end

            taskgraph_loop(unroll, cond, epilogue) do
                task_scalar_copy(next_rho, rho)
                task_spmv(row_ptr, col_idx, val, p, q, tl)
                task_vmul_spmv(tl, inv, q, v)
                task_dot(tl, c, v, part_cv, cv)
                task_scalar_div(rho, cv, alpha)
                task_copy(tl, r, s)
                task_axpy(tl, alpha, -1.0, v, s)
                task_axpy(tl, alpha, +1.0, p, x)
                task_spmv(row_ptr, col_idx, val, s, d, tl)
                task_vmul_spmv(tl, inv, d, t)
                task_dot(tl, t, s, part_ts, ts)
                task_dot(tl, t, t, part_tt, tt)
                task_scalar_div(ts, tt, omega)
                task_axpy(tl, omega, +1.0, s, x)
                task_copy(tl, s, r)
                task_axpy(tl, omega, -1.0, t, r)
                task_dot(tl, c, r, part_nr, next_rho)
                task_dot(tl, r, r, part_rr, rr)
                @pragma "omp target replayable(USE_TASKGRAPH) nowait default(none) depend(in: next_rho[1], rho[1], alpha[1], omega[1]) depend(out: beta[1]) map(present: next_rho, rho, alpha, omega, beta)" begin
                    @inbounds beta[1] = (next_rho[1] / rho[1]) * (alpha[1] / omega[1])
                end
                task_axpy(tl, omega, -1.0, v, p)
                task_xpby(tl, r, beta, p)
            end

            @pragma "omp taskwait"
        end
    end

    t1 = omp_get_wtime()

    @pragma "omp target exit data map(from: x) map(release: row_ptr, col_idx, val, inv, r, c, p, q, v, s, d, t, rho, next_rho, cv, ts, tt, alpha, omega, beta, rr, part_cv, part_ts, part_tt, part_nr, part_rr)"

    st.total_s = t1 - t0
end

function bicgstab_flops(A::SpMatrix, prm::KrylovParams)
    n, nnz = Float64(A.n), Float64(A.nnz)
    setup = KR_FLOP_DOT(n)
    per_iter = 2.0 * KR_FLOP_SPMV(nnz) + 2.0 * KR_FLOP_VMUL(n) + 5.0 * KR_FLOP_DOT(n) +
               5.0 * KR_FLOP_AXPY(n) + KR_FLOP_XPBY(n)
    return setup + prm.iters * per_iter
end

const krylov_descriptor =
    KrylovDescriptor("BiCGSTAB", KR_CONVDIFF, OPT_CONV, false, MAX_ITER, 0, bicgstab_solve, bicgstab_flops)

main(args::Vector{String}) = krylov_main(args, krylov_descriptor)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
