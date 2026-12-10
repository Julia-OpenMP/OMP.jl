# jlesc krylov cg: port of jlesc/openmp/krylov/cg/cg.cpp (NOASSERTION)
include(joinpath(@__DIR__, "..", "common", "driver.jl"))

const MAX_ITER = 50

function cg_solve(A::SpMatrix, b::Vector{Float64}, x::Vector{Float64}, prm::KrylovParams, st::KrylovStats)
    max_iter, unroll, print_dbg = prm.iters, prm.unroll, prm.print_dbg
    n, row_ptr, col_idx, val = A.n, A.row_ptr, A.col_idx, A.val

    tl = tiling_init(A, prm.T1, prm.T2)

    r = Vector{Float64}(undef, n)
    p = Vector{Float64}(undef, n)
    Ap = Vector{Float64}(undef, n)
    z = Vector{Float64}(undef, n)
    inv = Vector{Float64}(undef, n)

    gamma = Vector{Float64}(undef, 1)
    g_new = Vector{Float64}(undef, 1)
    pAp = Vector{Float64}(undef, 1)
    alpha = Vector{Float64}(undef, 1)
    beta = Vector{Float64}(undef, 1)

    part1 = Vector{Float64}(undef, tl.NTB1)
    part2 = Vector{Float64}(undef, tl.NTB1)

    spmat_extract_diagonal(A, inv)
    for i in 1:n
        inv[i] = 1.0 / inv[i]
    end
    for i in 1:n
        x[i] = 0.0
        r[i] = b[i]
    end

    @pragma "omp target enter data map(to: row_ptr, col_idx, val, inv, x, r) map(alloc: p, Ap, z, gamma, g_new, pAp, alpha, beta, part1, part2)"

    t0 = omp_get_wtime()

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            task_vmul(tl, inv, r, z)
            task_copy(tl, z, p)
            task_dot(tl, r, z, part2, gamma)
            @pragma "omp taskwait"

            prev_ts = Ref(omp_get_wtime())

            cond(done) = done < max_iter
            function epilogue(inst, done)
                if print_dbg
                    if INSTANCE_DRAINED
                        @pragma "omp target update from(g_new) depend(inout: g_new[1])"
                    else
                        @pragma "omp target update from(g_new) nowait depend(inout: g_new[1])"
                    end
                end
                if INSTANCE_DRAINED
                    krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(g_new[1]))
                else
                    @pragma "omp task replayable(USE_TASKGRAPH) default(none) firstprivate(inst, unroll, g_new, gamma, print_dbg, st) shared(prev_ts) depend(in: g_new[1], gamma[1])" begin
                        krylov_record(st, prev_ts, inst, unroll, print_dbg, () -> kr_sqrt(g_new[1]))
                    end
                end
            end

            taskgraph_loop(unroll, cond, epilogue) do
                task_spmv(row_ptr, col_idx, val, p, Ap, tl)
                task_dot_spmv(tl, p, Ap, part1, pAp)
                task_scalar_div(gamma, pAp, alpha)
                task_axpy(tl, alpha, +1.0, p, x)
                task_axpy_spmv(tl, alpha, -1.0, Ap, r)
                task_vmul(tl, inv, r, z)
                task_dot(tl, r, z, part2, g_new)
                task_scalar_div(g_new, gamma, beta)
                task_xpby(tl, z, beta, p)
                task_scalar_copy(g_new, gamma)
            end

            @pragma "omp taskwait"
        end
    end

    t1 = omp_get_wtime()

    @pragma "omp target exit data map(from: x) map(release: row_ptr, col_idx, val, inv, r, p, Ap, z, gamma, g_new, pAp, alpha, beta, part1, part2)"

    st.total_s = t1 - t0
end

function cg_flops(A::SpMatrix, prm::KrylovParams)
    n, nnz = Float64(A.n), Float64(A.nnz)
    setup = KR_FLOP_VMUL(n) + KR_FLOP_DOT(n)
    per_iter = KR_FLOP_SPMV(nnz) + KR_FLOP_DOT(n) + KR_FLOP_AXPY(n) + KR_FLOP_AXPY(n) +
               KR_FLOP_VMUL(n) + KR_FLOP_DOT(n) + KR_FLOP_XPBY(n)
    return setup + prm.iters * per_iter
end

const krylov_descriptor = KrylovDescriptor("CG", KR_SPD_STENCIL, OPT_STENCIL, false, MAX_ITER, 0, cg_solve, cg_flops)

main(args::Vector{String}) = krylov_main(args, krylov_descriptor)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
