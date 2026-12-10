# Driver of the KASTORS ports (common/main.c): an app includes this file and calls
# `kastors_main(args, run; options...)`. `run(params)` returns the time of one run in seconds
# (Gflop/s with `gflops = true`); each enabled option adds its command-line flag and column.
# Binaries built without OpenMP pass `openmp = false`.
using OMP, Printf

Base.@kwdef mutable struct UserParameters
    check::Bool = false
    succeed::Int = 0
    string2display::String = ""
    niter::Int = 1
    titer::Int = 0
    matrix_size::Int = 0
    submatrix_size::Int = 0
    blocksize::Int = 0
    iblocksize::Int = 0
    cutoff_depth::Int = 0
    cutoff_size::Int = 0
end

function kastors_main(args::Vector{String}, run::Function; msize::Bool = false, smsize::Bool = false,
                      bsize::Bool = false, ibsize::Bool = false, titer::Bool = false,
                      cutoff_size::Bool = false, cutoff_depth::Bool = false, gflops::Bool = false,
                      openmp::Bool = true)
    params = UserParameters()
    flags = Tuple{String,Bool,Symbol,String}[
        ("-i", true, :niter, "Number of iterations"),
        ("-r", titer, :titer, "Number ot timestep iteration"),
        ("-n", msize, :matrix_size, "Matrix size"),
        ("-m", smsize, :submatrix_size, "SubMatrix size"),
        ("-b", bsize, :blocksize, "Block size"),
        ("-ib", ibsize, :iblocksize, "Internal Block size"),
        ("-s", cutoff_size, :cutoff_size, "Cutoff (Size of the matrix)"),
        ("-d", cutoff_depth, :cutoff_depth, "Cutoff (depth)")]
    i = 1
    while i <= length(args)
        a = args[i]
        k = findfirst(f -> f[1] == a && f[2], flags)
        if a == "-c"
            params.check = true
        elseif a in ("-h", "--help")
            println("----------------------------------------------")
            println("-                KaStORS                     -")
            println("-   Kaapi Starpu OpenMP Runtime task Suite   -")
            println("----------------------------------------------")
            println("-h, --help : Show help information")
            println("-c : Ask to check result")
            foreach(f -> f[2] && println("$(f[1]) : $(f[4])"), flags)
            exit(0)
        elseif k !== nothing
            if i == length(args)
                println(stderr, "$a requires a number")
                exit(1)
            end
            i += 1
            setproperty!(params, flags[k][3], parse(Int, args[i]))
        else
            println(stderr, "Unknown parameter : $a")
        end
        i += 1
    end

    num_threads = 1
    if openmp # `_OPENMP`
        @pragma "omp parallel" begin
            @pragma "omp masked" begin
                num_threads = omp_get_num_threads()
            end
        end
    end

    run(params) # warmup
    times = zeros(params.niter)
    for i in 1:params.niter
        times[i] = run(params)
        sleep(5)
    end
    mean = sum(times) / params.niter
    stddev = sqrt(sum(abs2, times) / params.niter - mean^2)
    median = sort(times)[params.niter÷2+1]

    columns = [(msize, "Size", :matrix_size), (smsize, "Submatrix_size", :submatrix_size),
               (bsize, "Blocksize", :blocksize), (ibsize, "Internal_Blocksize", :iblocksize),
               (titer, "Iteration_time", :titer), (true, "Iterations", :niter),
               (cutoff_size, "Cutoff_Size", :cutoff_size), (cutoff_depth, "Cutoff_Depth", :cutoff_depth)]
    println("#Output follows this header :")
    print("##Progname ")
    foreach(c -> c[1] && print(c[2], " "), columns)
    println("Threads ", gflops ? "Gflops(Mean) " : "Time(Mean,sec) ", "startTime endTime Stddev")
    print(basename(PROGRAM_FILE), " ")
    foreach(c -> c[1] && print(getproperty(params, c[3]), " "), columns)
    @printf("%d %f 0 0 %f\n", num_threads, mean, stddev)
    @printf("#Experience summarry : avg : %f :: std : %f :: min : %f :: max : %f :: median : %f\n",
            mean, stddev, minimum(times), maximum(times), median)
    params.check &&
        println("Check : ", params.succeed == 0 ? "fail" : params.succeed > 1 ? "not implemented" : "success")
    print(params.string2display)
    println()
end
