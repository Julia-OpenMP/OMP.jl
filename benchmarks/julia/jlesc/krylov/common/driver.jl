# jlesc krylov: port of jlesc/openmp/krylov/common/driver.{h,cpp} (NOASSERTION)
include(joinpath(@__DIR__, "..", "..", "common", "tasking.jl"))
include(joinpath(@__DIR__, "spmat.jl"))
include(joinpath(@__DIR__, "kernels.jl"))
using OMP, Printf

const GRID_N = 64

Base.@kwdef mutable struct KrylovParams
    N::Int = GRID_N
    iters::Int = 0
    m::Int = 0
    T1::Int = 0
    T2::Int = 0
    stencil::Int = SPMAT_STENCIL_27PT
    conv::Float64 = 1.0
    sigma::Float64 = 0.0
    print_dbg::Bool = false
    unroll::Int = 1
    mtx::Union{Nothing,String} = nothing
end

"Timing statistics; `iter_ms[k]` is the time of instance k-1 in ms per iteration."
mutable struct KrylovStats
    niter::Int
    total_s::Float64
    iter_ms::Vector{Float64}
end

krylov_stats_init(niter::Int) = KrylovStats(niter, 0.0, zeros(max(niter, 1)))

KR_FLOP_SPMV(nnz) = 2.0 * nnz
KR_FLOP_DOT(n) = 2.0 * n
KR_FLOP_AXPY(n) = 2.0 * n
KR_FLOP_XPBY(n) = 2.0 * n
KR_FLOP_VMUL(n) = 1.0 * n
KR_FLOP_SCAL(n) = 1.0 * n

@enum KrProblem KR_SPD_STENCIL KR_CONVDIFF KR_STENCIL_SHIFT

const OPT_STENCIL = 0x1
const OPT_CONV = 0x2
const OPT_SHIFT = 0x4
const OPT_MEM = 0x8

struct KrylovDescriptor{S,F}
    name::String
    problem::KrProblem
    opt_mask::UInt8
    restarted::Bool
    default_iters::Int
    default_m::Int
    solve::S  # (A, b, x, prm, st): fills x, st.iter_ms and st.total_s
    flops::F  # (A, prm) -> theoretical FLOPs
end

"Epilogue of an instance: records its time per iteration and, with -p, prints `resid()`."
function krylov_record(st::KrylovStats, prev_ts::Base.RefValue{Float64}, inst::Int, unroll::Int,
                       print_dbg::Bool, resid)
    now = omp_get_wtime()
    st.iter_ms[inst+1] = (now - prev_ts[]) * 1000.0 / unroll
    prev_ts[] = now
    print_dbg && @printf("  instance %4d   residual = %.6e   exec = %8.3f ms/iter\n", inst, resid(), st.iter_ms[inst+1])
end

function krylov_stats_report(s::KrylovStats, taskgraph::Bool, flops::Float64)
    println("Statistics")
    @printf("  %-27s : %10.4f s\n", "total solve time", s.total_s)
    if flops > 0.0
        @printf("  %-27s : %10.4e FLOP\n", "theoretical flops", flops)
        s.total_s > 0.0 && @printf("  %-27s : %10.3f GFLOP/s\n", "performance", flops / s.total_s / 1e9)
    end
    s.niter >= 1 && @printf("  %-27s : %10.3f ms\n", "instance 0" * (taskgraph ? " (record)" : ""), s.iter_ms[1])
    s.niter >= 2 && @printf("  %-27s : %10.3f ms\n", "instance 1" * (taskgraph ? " (1st replay)" : ""), s.iter_ms[2])
    if s.niter >= 3
        cnt = s.niter - 2
        mean = sum(@view s.iter_ms[3:s.niter]) / cnt
        var = 0.0
        for i in 3:s.niter
            var += (s.iter_ms[i] - mean)^2
        end
        stddev = cnt > 1 ? sqrt(var / (cnt - 1)) : 0.0
        @printf("  %-27s : %10.3f ms   (%d instances)\n", "instances 2..$(s.niter - 1) (avg)", mean, cnt)
        @printf("  %-27s : %10.3f ms\n", "instances 2..$(s.niter - 1) (stddev)", stddev)
    end
end

c_atoi(s::AbstractString) = (m = match(r"^\s*[+-]?\d+", s)) === nothing ? 0 : parse(Int, m.match)
c_atof(s::AbstractString) = something(tryparse(Float64, strip(s)), 0.0)

function usage(prog::AbstractString, d::KrylovDescriptor)
    io = stderr
    @printf(io, "Usage: %s [-n N] [-i %s] [-t T1] [-s T2] [-M FILE]", prog, d.restarted ? "RESTARTS" : "ITER")
    d.opt_mask & OPT_MEM != 0 && print(io, " [-m MEM]")
    d.opt_mask & OPT_STENCIL != 0 && print(io, " [-S {7|27}]")
    d.opt_mask & OPT_SHIFT != 0 && print(io, " [-g SIGMA]")
    d.opt_mask & OPT_CONV != 0 && print(io, " [-c CONV]")
    print(io, " [-p]\n")
    println(io, "  -M FILE    import the matrix from a Matrix Market .mtx file")
    println(io, "             (SuiteSparse); overrides the built-in generator and -n")
    @printf(io, "  -n N       cubic grid: solve an N*N*N system   (default %d)\n", GRID_N)
    if d.restarted
        @printf(io, "  -i RESTARTS number of restart cycles            (default %d)\n", d.default_iters)
    else
        @printf(io, "  -i ITER    fixed number of %-8s iterations (default %d)\n", d.name, d.default_iters)
    end
    print(io, "  -t T1      number of tasks per vector op        (default: omp threads)\n" *
              "  -s T2      number of SpMV sub-tasks per block   (default: omp threads)\n")
    d.opt_mask & OPT_MEM != 0 &&
        @printf(io, "  -m MEM     Krylov subspace size (restart)      (default %d)\n", d.default_m)
    d.opt_mask & OPT_STENCIL != 0 && print(io, "  -S STENCIL 7- or 27-point 3-D stencil           (default 27)\n")
    d.opt_mask & OPT_SHIFT != 0 &&
        print(io, "  -g SIGMA   shift the diagonal by -SIGMA (indefinite test) (default 0)\n")
    d.opt_mask & OPT_CONV != 0 && print(io, "  -c CONV    convection strength (0 => symmetric) (default 1.00)\n")
    unit = d.restarted ? "restart" : "iteration"
    @printf(io, "  -p         print the residual at each %s\n", unit)
    @printf(io, "  -u UNROLL  %ss per taskgraph instance          (default 1)\n", unit)
    println(io, "             The taskgraph construct carries an implicit taskgroup, so")
    @printf(io, "             consecutive instances cannot overlap; unrolling UNROLL %ss\n", unit)
    println(io, "             into one instance recovers that overlap inside the graph and")
    println(io, "             amortizes the barrier. Must divide -i. Inert without the")
    println(io, "             taskgraph (USE_TASKGRAPH=0).")
end

function krylov_main(args::Vector{String}, d::KrylovDescriptor)
    prog = isempty(PROGRAM_FILE) ? lowercase(d.name) : PROGRAM_FILE
    prm = KrylovParams(iters = d.default_iters, m = d.default_m)

    i = 1
    while i <= length(args)
        a = args[i]
        has = i < length(args)
        if a == "-n" && has
            prm.N = c_atoi(args[i+=1])
        elseif a == "-i" && has
            prm.iters = c_atoi(args[i+=1])
        elseif a == "-t" && has
            prm.T1 = c_atoi(args[i+=1])
        elseif a == "-s" && has
            prm.T2 = c_atoi(args[i+=1])
        elseif a == "-M" && has
            prm.mtx = args[i+=1]
        elseif d.opt_mask & OPT_MEM != 0 && a == "-m" && has
            prm.m = c_atoi(args[i+=1])
        elseif d.opt_mask & OPT_STENCIL != 0 && a == "-S" && has
            prm.stencil = c_atoi(args[i+=1])
        elseif d.opt_mask & OPT_SHIFT != 0 && a == "-g" && has
            prm.sigma = c_atof(args[i+=1])
        elseif d.opt_mask & OPT_CONV != 0 && a == "-c" && has
            prm.conv = c_atof(args[i+=1])
        elseif a == "-u" && has
            prm.unroll = c_atoi(args[i+=1])
        elseif a == "-p"
            prm.print_dbg = true
        elseif a == "-h"
            usage(prog, d)
            return
        else
            println(stderr, "unknown argument: ", a)
            usage(prog, d)
            exit(1)
        end
        i += 1
    end
    # USE_TARGET=1 default: one tile per op
    prm.T1 <= 0 && (prm.T1 = 1)
    prm.T2 <= 0 && (prm.T2 = 1)
    prm.m <= 0 && (prm.m = d.default_m)

    prm.unroll < 1 && (prm.unroll = 1)
    if d.restarted && prm.unroll > 1
        @printf(stderr, "%s: -u is not supported for a restarted solver (forcing -u 1)\n", d.name)
        prm.unroll = 1
    end
    if prm.iters % prm.unroll != 0
        iters = (prm.iters ÷ prm.unroll) * prm.unroll
        if iters == 0
            @printf(stderr, "-u %d exceeds -i %d: nothing to run\n", prm.unroll, prm.iters)
            exit(1)
        end
        @printf(stderr, "-i %d is not a multiple of -u %d: running %d iterations\n", prm.iters, prm.unroll, iters)
        prm.iters = iters
    end
    if d.opt_mask & OPT_STENCIL != 0 && prm.stencil != SPMAT_STENCIL_7PT && prm.stencil != SPMAT_STENCIL_27PT
        prm.stencil = SPMAT_STENCIL_27PT
    end

    mtx = prm.mtx
    A, b, xexact = if mtx !== nothing
        spmat_load_matrixmarket(mtx)
    elseif d.problem == KR_CONVDIFF
        spmat_generate_convdiff(prm.N, prm.N, prm.N, prm.conv)
    else
        spmat_generate_stencil(prm.N, prm.N, prm.N, prm.stencil)
    end
    if mtx === nothing && d.problem == KR_STENCIL_SHIFT && prm.sigma != 0.0
        spmat_shift_diagonal(A, prm.sigma)
        b .-= prm.sigma  # keeps xexact = 1
    end

    if d.restarted
        @printf("Krylov %s(%d) (Jacobi-preconditioned)\n", d.name, prm.m)
    else
        @printf("Krylov %s (Jacobi-preconditioned)\n", d.name)
    end
    println("  backend    : GPU (omp target)")
    println("  exec mode  : asynchronous (tasks + depend)")
    println("  taskgraph  : ", USE_TASKGRAPH ? "on" : "off")
    prm.unroll > 1 && @printf("  unroll     : %d %ss per taskgraph instance (%d instances)\n",
                              prm.unroll, d.restarted ? "restart" : "iteration", prm.iters ÷ prm.unroll)
    if mtx !== nothing
        println("  matrix     : Matrix Market file ", mtx)
        @printf("  size       : n = %d, nnz = %d\n", A.n, A.nnz)
    else
        if d.problem == KR_SPD_STENCIL
            @printf("  matrix     : %d-pt stencil (SPD)\n", prm.stencil)
        elseif d.problem == KR_STENCIL_SHIFT
            @printf("  matrix     : %d-pt stencil, diagonal shift sigma = %.3f (%s)\n",
                    prm.stencil, prm.sigma, prm.sigma == 0.0 ? "SPD" : "indefinite")
        else
            @printf("  matrix     : convection-diffusion (conv = %.2f, %s)\n",
                    prm.conv, prm.conv == 0.0 ? "symmetric" : "nonsymmetric")
        end
        @printf("  grid       : %d x %d x %d  (n = %d, nnz = %d)\n", prm.N, prm.N, prm.N, A.n, A.nnz)
    end
    if d.restarted
        @printf("  restarts   : %d  x  m = %d  (%d Arnoldi steps)\n", prm.iters, prm.m, prm.iters * prm.m)
    else
        @printf("  iterations : %d\n", prm.iters)
    end
    @printf("  tasks      : T1 = %d (vectors), T2 = %d (SpMV sub-blocks)\n", prm.T1, prm.T2)
    @printf("  omp threads: %d\n", omp_get_max_threads())

    x = Vector{Float64}(undef, A.n)
    st = krylov_stats_init(prm.iters ÷ prm.unroll)

    d.solve(A, b, x, prm, st)

    Ax = Vector{Float64}(undef, A.n)
    spmat_spmv(A, x, Ax)
    res2, b2, err2, xe2 = 0.0, 0.0, 0.0, 0.0
    for i in 1:A.n
        ri = b[i] - Ax[i]
        ei = x[i] - xexact[i]
        res2 += ri * ri
        b2 += b[i] * b[i]
        err2 += ei * ei
        xe2 += xexact[i] * xexact[i]
    end
    println("Results")
    @printf("  relative residual     : %.6e   (||b-Ax|| / ||b||)\n", sqrt(res2 / b2))
    @printf("  relative error        : %.6e   (||x-xexact|| / ||xexact||)\n", sqrt(err2 / xe2))

    krylov_stats_report(st, USE_TASKGRAPH, d.flops(A, prm))
    return
end
