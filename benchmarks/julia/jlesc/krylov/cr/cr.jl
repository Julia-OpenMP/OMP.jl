# jlesc krylov cr: port of jlesc/openmp/krylov/cr/cr.cpp (NOASSERTION)
include(joinpath(@__DIR__, "..", "common", "driver.jl"))

const MAX_ITER = 50

function cr_solve(A::SpMatrix, b::Vector{Float64}, x::Vector{Float64}, prm::KrylovParams, st::KrylovStats)
    max_iter, unroll, print_dbg = prm.iters, prm.unroll, prm.print_dbg
    n, row_ptr, col_idx, val = A.n, A.row_ptr, A.col_idx, A.val

    tl = tiling_init(A, prm.T1, prm.T2)

    r = Vector{Float64}(undef, n)
    p = Vector{Float64}(undef, n)
    q = Vector{Float64}(undef, n)
    Ar = Vector{Float64}(undef, n)
    Mq = Vector{Float64}(undef, n)
    inv = Vector{Float64}(undef, n)

    rho = Vector{Float64}(undef, 1)
    rho_bar = Vector{Float64}(undef, 1)
    qMq = Vector{Float64}(undef, 1)
    alpha = Vector{Float64}(undef, 1)
    beta = Vector{Float64}(undef, 1)

    part_qMq = Vector{Float64}(undef, tl.NTB1)
    part_rho = Vector{Float64}(undef, tl.NTB1)

    spmat_extract_diagonal(A, inv)
    for i in 1:n
        inv[i] = 1.0 / inv[i]
    end
    for i in 1:n
        x[i] = 0.0
        r[i] = inv[i] * b[i]
    end

    @pragma "omp target enter data map(to: row_ptr, col_idx, val, inv, x, r) map(alloc: p, q, Ar, Mq, rho, rho_bar, qMq, alpha, beta, part_qMq, part_rho)"

    t0 = omp_get_wtime()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            task_spmv(row_ptr, col_idx, val, r, Ar, tl)
            task_copy(tl, r, p)
            task_copy_spmv(tl, Ar, q)
            task_dot_spmv(tl, r, Ar, part_rho, rho)
            @pragma "omp taskwait"

            prev_ts = Ref(omp_get_wtime())

            cond(done) = done < max_iter
            function epilogue(inst, done)
                if print_dbg
                    if INSTANCE_DRAINED
                        @pragma "omp target update from(rho) depend(inout: rho[1])"
                    else
                        @pragma "omp target update from(rho) nowait depend(inout: rho[1])"
                    end
                end
                if INSTANCE_DRAINED
                    krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(abs(rho[1])))
                else
                    @pragma "omp task replayable(USE_TASKGRAPH) default(none) firstprivate(inst, unroll, rho, print_dbg, st) shared(prev_ts) depend(in: rho[1])" begin
                        krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(abs(rho[1])))
                    end
                end
            end

            taskgraph_loop(unroll, cond, epilogue) do
                task_vmul(tl, inv, q, Mq)
                task_dot(tl, q, Mq, part_qMq, qMq)
                task_scalar_div(rho, qMq, alpha)
                task_axpy(tl, alpha, +1.0, p, x)
                task_axpy(tl, alpha, -1.0, Mq, r)
                task_spmv(row_ptr, col_idx, val, r, Ar, tl)
                task_scalar_copy(rho, rho_bar)
                task_dot_spmv(tl, r, Ar, part_rho, rho)
                task_scalar_div(rho, rho_bar, beta)
                task_xpby(tl, r, beta, p)
                task_xpby_spmv(tl, Ar, beta, q)
            end

            @pragma "omp taskwait"
        end
    end

    t1 = omp_get_wtime()

    @pragma "omp target exit data map(from: x) map(release: row_ptr, col_idx, val, inv, r, p, q, Ar, Mq, rho, rho_bar, qMq, alpha, beta, part_qMq, part_rho)"

    st.total_s = t1 - t0
end

function cr_flops(A::SpMatrix, prm::KrylovParams)
    n, nnz = Float64(A.n), Float64(A.nnz)
    setup = KR_FLOP_SPMV(nnz) + KR_FLOP_DOT(n)
    per_iter = KR_FLOP_VMUL(n) + KR_FLOP_DOT(n) + KR_FLOP_AXPY(n) + KR_FLOP_AXPY(n) +
               KR_FLOP_SPMV(nnz) + KR_FLOP_DOT(n) + KR_FLOP_XPBY(n) + KR_FLOP_XPBY(n)
    return setup + prm.iters * per_iter
end

const krylov_descriptor = KrylovDescriptor("CR", KR_SPD_STENCIL, OPT_STENCIL, false, MAX_ITER, 0, cr_solve, cr_flops)

main(args::Vector{String}) = krylov_main(args, krylov_descriptor)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
