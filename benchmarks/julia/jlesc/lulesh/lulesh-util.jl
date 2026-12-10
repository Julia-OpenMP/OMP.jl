# jlesc lulesh: port of jlesc/openmp/lulesh/lulesh-util.cc (BSD-3-Clause)

# strtol-style conversion: an integer optionally followed by a space; `nothing` on error.
function StrToInt(token::AbstractString)
    m = match(r"^\s*[+-]?\d+(?= |\z)", token)
    return m === nothing ? nothing : tryparse(Int, m.match)
end

function PrintCommandLineOptions(execname, myRank)
    if myRank == 0
        @printf("Usage: %s [opts]\n", execname)
        @printf(" where [opts] is one or more of:\n")
        @printf(" -q              : quiet mode - suppress all stdout\n")
        @printf(" -i <iterations> : number of cycles to run\n")
        @printf(" -s <size>       : length of cube mesh along side\n")
        @printf(" -r <numregions> : Number of distinct regions (def: 11)\n")
        @printf(" -b <balance>    : Load balance between regions of a domain (def: 1)\n")
        @printf(" -c <cost>       : Extra cost of more expensive regions (def: 1)\n")
        @printf(" -f <numfiles>   : Number of files to split viz dump into (def: (np+10)/9)\n")
        @printf(" -p              : Print out progress\n")
        @printf(" -v              : Output viz file (requires compiling with -DVIZ_MESH\n")
        @printf(" -nb             : Number of tasks per loop\n")
        @printf(" -u <unroll>     : Cycles per taskgraph instance (def: 1). The taskgraph\n")
        @printf("                   construct carries an implicit taskgroup, so consecutive\n")
        @printf("                   instances cannot overlap; unrolling <unroll> cycles into\n")
        @printf("                   one instance recovers that overlap inside the graph and\n")
        @printf("                   amortizes the barrier. Must divide -i. No effect without\n")
        @printf("                   the taskgraph (USE_TASKGRAPH=0).\n")
        @printf(" -h              : This message\n")
        @printf("\n\n")
    end
end

function ParseError(message, myRank)
    if myRank == 0
        @printf("%s\n", message)
        exit(-1)
    end
end

function IntOption!(opts::CmdLineOpts, field::Symbol, args, i, myRank, missing_msg, parse_msg; lo = typemin(Int))
    if i + 1 > length(args)
        ParseError(missing_msg, myRank)
    end
    val = StrToInt(args[i+1])
    if val === nothing || val < lo
        ParseError(parse_msg, myRank)
    end
    setproperty!(opts, field, val)
end

function ParseCommandLineOptions(args::Vector{String}, myRank, opts::CmdLineOpts)
    i = 1
    while i <= length(args)
        arg = args[i]
        if arg == "-i"
            IntOption!(opts, :its, args, i, myRank, "Missing integer argument to -i",
                       "Parse Error on option -i integer value required after argument\n")
            i += 2
        elseif arg == "-s"
            IntOption!(opts, :nx, args, i, myRank, "Missing integer argument to -s\n",
                       "Parse Error on option -s integer value required after argument\n")
            i += 2
        elseif arg == "-nb"
            IntOption!(opts, :nb, args, i, myRank, "Missing integer argument to -s\n",
                       "Parse Error on option -nb integer value required after argument\n")
            i += 2
        elseif arg == "-u"
            IntOption!(opts, :unroll, args, i, myRank, "Missing integer argument to -u\n",
                       "Parse Error on option -u positive integer value required after argument\n"; lo = 1)
            i += 2
        elseif arg == "-r"
            IntOption!(opts, :numReg, args, i, myRank, "Missing integer argument to -r\n",
                       "Parse Error on option -r integer value required after argument\n")
            i += 2
        elseif arg == "-f"
            IntOption!(opts, :numFiles, args, i, myRank, "Missing integer argument to -f\n",
                       "Parse Error on option -f integer value required after argument\n")
            i += 2
        elseif arg == "-p"
            opts.showProg = 1
            i += 1
        elseif arg == "-q"
            opts.quiet = 1
            i += 1
        elseif arg == "-b"
            IntOption!(opts, :balance, args, i, myRank, "Missing integer argument to -b\n",
                       "Parse Error on option -b integer value required after argument\n")
            i += 2
        elseif arg == "-c"
            IntOption!(opts, :cost, args, i, myRank, "Missing integer argument to -c\n",
                       "Parse Error on option -c integer value required after argument\n")
            i += 2
        elseif arg == "-v"
            # the VisIt dump (VIZ_MESH) is not ported
            ParseError("Use of -v requires compiling with -DVIZ_MESH\n", myRank)
            i += 1
        elseif arg == "-z"
            val = i + 1 <= length(args) ? StrToInt(args[i+1]) : nothing
            val === nothing || (opts.iteration_cap = val)
            i += 2
        elseif arg == "-h"
            PrintCommandLineOptions(PROGRAM_FILE, myRank)
            exit(0)
        else
            PrintCommandLineOptions(PROGRAM_FILE, myRank)
            ParseError("ERROR: Unknown command line argument: $arg\n", myRank)
        end
    end
end

function VerifyAndWriteFinalOutput(elapsed_time, domain::Domain, nx, numRanks, numThreads)
    # GrindTime1 only takes a single domain into account (processor speed independent of MPI);
    # GrindTime2 takes into account speedups from MPI parallelism
    grindTime1 = ((elapsed_time * 1e6) / domain.cycle) / (nx * nx * nx)
    grindTime2 = grindTime1 / numRanks
    fom = 1000.0 / grindTime2 # zones per second

    e = domain.e
    ElemId = 1
    @printf("Run completed:  \n")
    @printf(":   Problem size             :  %i \n", nx)
    @printf(":   MPI tasks                :  %i \n", numRanks)
    @printf(":   OpenMP threads           :  %i \n", numThreads)
    @printf(":   Iteration count          :  %i \n", domain.cycle)
    @printf(":   Final Origin Energy      : %12.6e \n", e[ElemId])

    MaxAbsDiff = Real_t(0.0)
    TotalAbsDiff = Real_t(0.0)
    MaxRelDiff = Real_t(0.0)
    TotalRelDiff = Real_t(0.0)

    for j in 0:nx-1
        for k in j+1:nx-1
            AbsDiff = abs(e[j*nx+k+1] - e[k*nx+j+1])
            TotalAbsDiff += AbsDiff

            if MaxAbsDiff < AbsDiff
                MaxAbsDiff = AbsDiff
            end

            RelDiff = AbsDiff / e[k*nx+j+1]
            if e[k*nx+j+1] != 0.0
                TotalRelDiff += abs(RelDiff)
            else
                TotalRelDiff += abs(AbsDiff)
            end

            if MaxRelDiff < RelDiff
                MaxRelDiff = RelDiff
            end
        end
    end

    # Quick symmetry check
    @printf("Testing Plane 0 of Energy Array on rank 0:\n")
    @printf(":      MaxAbsDiff            : %12.6e\n", MaxAbsDiff)
    @printf(":      TotalAbsDiff          : %12.6e\n", TotalAbsDiff)
    @printf(":      MaxRelDiff            : %12.6e\n", MaxRelDiff)
    @printf(":      TotalRelDiff          : %12.6e\n", TotalRelDiff)
    @printf(":   Verification (TrD<1e-09) : %s    \n", (TotalRelDiff < 1e-09) ? "pass" : "fail")

    # Timing information
    @printf(":Elapsed time (s)            : %10.2f \n", elapsed_time)
    @printf(":Grind time (us/z/c) per dom : %10.8g \n", grindTime1)
    @printf(":Grind time (us/z/c) overall : %10.8g \n", grindTime2)
    @printf(":FOM (z/s)                   : %10.8g \t\n", fom)

    return fom
end
