# parallel-for HPCCG: port of parallel-for/HPCCG/main.cpp, parallel-for/HPCCG/HPCCG.cpp (BSD-3-Clause)
using OMP, Printf

include(joinpath(@__DIR__, "HPC_Sparse_Matrix.jl"))
include(joinpath(@__DIR__, "generate_matrix.jl"))
include(joinpath(@__DIR__, "read_HPC_row.jl"))
include(joinpath(@__DIR__, "mytimer.jl"))
include(joinpath(@__DIR__, "HPC_sparsemv.jl"))
include(joinpath(@__DIR__, "ddot.jl"))
include(joinpath(@__DIR__, "waxpby.jl"))
include(joinpath(@__DIR__, "compute_residual.jl"))
include(joinpath(@__DIR__, "dump_matlab_matrix.jl"))
include(joinpath(@__DIR__, "YAML_Element.jl"))
include(joinpath(@__DIR__, "YAML_Doc.jl"))

# cout << double
fmt(x::Float64) = lowercase(@sprintf("%g", x))

function HPCCG(A::HPC_Sparse_Matrix, b::Vector{Float64}, x::Vector{Float64}, max_iter::Int,
               tolerance::Float64, times::Vector{Float64})
    t_begin = mytimer()

    t0 = 0.0
    t1 = 0.0
    t2 = 0.0
    t3 = 0.0
    nrow = A.local_nrow
    ncol = A.local_ncol

    r = Vector{Float64}(undef, nrow)
    p = Vector{Float64}(undef, ncol)
    Ap = Vector{Float64}(undef, nrow)

    normr = 0.0
    rtrans = 0.0
    oldrtrans = 0.0
    niters = 0

    rank = 0

    print_freq = max_iter ÷ 10
    print_freq > 50 && (print_freq = 50)
    print_freq < 1 && (print_freq = 1)

    t0 = mytimer(); waxpby(nrow, 1.0, x, 0.0, x, p); t2 += mytimer() - t0
    t0 = mytimer(); HPC_sparsemv(A, p, Ap); t3 += mytimer() - t0
    t0 = mytimer(); waxpby(nrow, 1.0, b, -1.0, Ap, r); t2 += mytimer() - t0
    t0 = mytimer(); rtrans = ddot(nrow, r, r); t1 += mytimer() - t0
    normr = sqrt(rtrans)

    rank == 0 && println("Initial Residual = ", fmt(normr))

    k = 1
    while k < max_iter && normr > tolerance
        if k == 1
            t0 = mytimer(); waxpby(nrow, 1.0, r, 0.0, r, p); t2 += mytimer() - t0
        else
            oldrtrans = rtrans
            t0 = mytimer(); rtrans = ddot(nrow, r, r); t1 += mytimer() - t0
            beta = rtrans / oldrtrans
            t0 = mytimer(); waxpby(nrow, 1.0, r, beta, p, p); t2 += mytimer() - t0
        end
        normr = sqrt(rtrans)
        if rank == 0 && (k % print_freq == 0 || k + 1 == max_iter)
            println("Iteration = ", k, "   Residual = ", fmt(normr))
        end

        t0 = mytimer(); HPC_sparsemv(A, p, Ap); t3 += mytimer() - t0
        alpha = 0.0
        t0 = mytimer(); alpha = ddot(nrow, p, Ap); t1 += mytimer() - t0
        alpha = rtrans / alpha
        t0 = mytimer(); waxpby(nrow, 1.0, x, alpha, p, x)
        waxpby(nrow, 1.0, r, -alpha, Ap, r); t2 += mytimer() - t0
        niters = k
        k += 1
    end

    times[2] = t1 # ddot time
    times[3] = t2 # waxpby time
    times[4] = t3 # sparsemv time
    times[1] = mytimer() - t_begin
    return niters, normr
end

function main(args::Vector{String})
    times = zeros(4)
    nx = ny = nz = 0

    size = 1
    rank = 0

    if length(args) != 1 && length(args) != 3
        if rank == 0
            println(stderr, "Usage:\n",
                    "Mode 1: ", PROGRAM_FILE, " nx ny nz\n",
                    "     where nx, ny and nz are the local sub-block dimensions, or\n",
                    "Mode 2: ", PROGRAM_FILE, " HPC_data_file \n",
                    "     where HPC_data_file is a globally accessible file containing matrix data.")
        end
        exit(1)
    end

    if length(args) == 3
        nx = parse(Int, args[1])
        ny = parse(Int, args[2])
        nz = parse(Int, args[3])
        A, x, b, xexact = generate_matrix(nx, ny, nz)
    else
        A, x, b, xexact = read_HPC_row(args[1])
    end

    dump_matrix = false
    dump_matrix && size <= 4 && dump_matlab_matrix(A, rank)

    t1 = mytimer()
    max_iter = 150
    tolerance = 0.0 # all runs do max_iter iterations
    precompile(HPCCG, typeof.((A, b, x, max_iter, tolerance, times))) # compiled before its timer starts
    niters, normr = HPCCG(A, b, x, max_iter, tolerance, times)

    if rank == 0
        fniters = Float64(niters)
        fnrow = Float64(A.total_nrow)
        fnnz = Float64(A.total_nnz)
        fnops_ddot = fniters * 4 * fnrow
        fnops_waxpby = fniters * 6 * fnrow
        fnops_sparsemv = fniters * 2 * fnnz
        fnops = fnops_ddot + fnops_waxpby + fnops_sparsemv

        doc = YAML_Doc("hpccg", "1.0")

        add(doc, "Parallelism", "")
        add(get(doc, "Parallelism"), "MPI not enabled", "")

        nthreads = Cint(1)
        @pragma "omp parallel" begin
            nthreads = omp_get_num_threads()
        end
        add(get(doc, "Parallelism"), "Number of OpenMP threads", nthreads)

        add(doc, "Dimensions", "")
        add(get(doc, "Dimensions"), "nx", nx)
        add(get(doc, "Dimensions"), "ny", ny)
        add(get(doc, "Dimensions"), "nz", nz)

        add(doc, "Number of iterations", niters)
        add(doc, "Final residual", normr)
        add(doc, "#********** Performance Summary (times in sec) ***********", "")

        add(doc, "Time Summary", "")
        add(get(doc, "Time Summary"), "Total   ", times[1])
        add(get(doc, "Time Summary"), "DDOT    ", times[2])
        add(get(doc, "Time Summary"), "WAXPBY  ", times[3])
        add(get(doc, "Time Summary"), "SPARSEMV", times[4])

        add(doc, "FLOPS Summary", "")
        add(get(doc, "FLOPS Summary"), "Total   ", fnops)
        add(get(doc, "FLOPS Summary"), "DDOT    ", fnops_ddot)
        add(get(doc, "FLOPS Summary"), "WAXPBY  ", fnops_waxpby)
        add(get(doc, "FLOPS Summary"), "SPARSEMV", fnops_sparsemv)

        add(doc, "MFLOPS Summary", "")
        add(get(doc, "MFLOPS Summary"), "Total   ", fnops / times[1] / 1.0E6)
        add(get(doc, "MFLOPS Summary"), "DDOT    ", fnops_ddot / times[2] / 1.0E6)
        add(get(doc, "MFLOPS Summary"), "WAXPBY  ", fnops_waxpby / times[3] / 1.0E6)
        add(get(doc, "MFLOPS Summary"), "SPARSEMV", fnops_sparsemv / (times[4]) / 1.0E6)

        yaml = generateYAML(doc)
        print(yaml)
    end

    # compute_residual(A.local_nrow, x, xexact) is disabled in the C
    return 0
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
