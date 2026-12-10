# parallel-for LULESH: port of parallel-for/LULESH/lulesh-util.cc (BSD-3-Clause)

# strtol(token, &endptr, 10), accepted if followed by ' ' or the end
function StrToInt(token::String)
    m = match(r"^\s*[+-]?\d+", token)
    m === nothing && return 0, Int_t(0)
    rest = SubString(token, ncodeunits(m.match) + 1)
    return Int(isempty(rest) || rest[1] == ' '), parse(Int, m.match) % Int_t
end

function PrintCommandLineOptions(execname::String, myRank)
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
        @printf(" -h              : This message\n")
        @printf("\n\n")
    end
end

function ParseError(message::String, myRank)
    if myRank == 0
        @printf("%s\n", message)
        exit(-1)
    end
end

function ParseCommandLineOptions(args::Vector{String}, myRank, opts::cmdLineOpts)
    argc = length(args) + 1
    argv(i) = i == 0 ? PROGRAM_FILE : args[i]
    if argc > 1
        i = 1

        while i < argc
            if argv(i) == "-i"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -i", myRank)
                end
                ok, opts.its = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -i integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-s"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -s\n", myRank)
                end
                ok, opts.nx = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -s integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-r"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -r\n", myRank)
                end
                ok, opts.numReg = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -r integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-f"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -f\n", myRank)
                end
                ok, opts.numFiles = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -f integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-p"
                opts.showProg = 1
                i += 1
            elseif argv(i) == "-q"
                opts.quiet = 1
                i += 1
            elseif argv(i) == "-b"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -b\n", myRank)
                end
                ok, opts.balance = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -b integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-c"
                if i + 1 >= argc
                    ParseError("Missing integer argument to -c\n", myRank)
                end
                ok, opts.cost = StrToInt(argv(i + 1))
                if ok == 0
                    ParseError("Parse Error on option -c integer value required after argument\n", myRank)
                end
                i += 2
            elseif argv(i) == "-v"
                # no VIZ_MESH (silo) build
                ParseError("Use of -v requires compiling with -DVIZ_MESH\n", myRank)
                i += 1
            elseif argv(i) == "-h"
                PrintCommandLineOptions(argv(0), myRank)
                exit(0)
            else
                PrintCommandLineOptions(argv(0), myRank)
                msg = @sprintf("ERROR: Unknown command line argument: %s\n", argv(i))
                ParseError(msg, myRank)
            end
        end
    end
end

function VerifyAndWriteFinalOutput(elapsed_time::Real_t, locDom::Domain, nx, numRanks)
    # GrindTime1 only takes a single domain into account; GrindTime2 the speedup from MPI.
    nx8 = Int64(nx)
    grindTime1 = ((elapsed_time * 1e6) / locDom.cycle) / (nx8 * nx8 * nx8)
    grindTime2 = ((elapsed_time * 1e6) / locDom.cycle) / (nx8 * nx8 * nx8 * numRanks)

    ElemId = 1
    print("Run completed:\n")
    print("   Problem size        =  ", nx, "\n")
    print("   MPI tasks           =  ", numRanks, "\n")
    print("   Iteration count     =  ", locDom.cycle, "\n")
    @printf("   Final Origin Energy =  %12.6e\n", locDom.e[ElemId])

    MaxAbsDiff = Real_t(0.0)
    TotalAbsDiff = Real_t(0.0)
    MaxRelDiff = Real_t(0.0)

    for j in 0:nx-1
        for k in j+1:nx-1
            AbsDiff = FABS(locDom.e[j*nx+k+1] - locDom.e[k*nx+j+1])
            TotalAbsDiff += AbsDiff

            if MaxAbsDiff < AbsDiff
                MaxAbsDiff = AbsDiff
            end

            RelDiff = AbsDiff / locDom.e[k*nx+j+1]

            if MaxRelDiff < RelDiff
                MaxRelDiff = RelDiff
            end
        end
    end

    # Quick symmetry check
    print("   Testing Plane 0 of Energy Array on rank 0:\n")
    @printf("        MaxAbsDiff   = %12.6e\n", MaxAbsDiff)
    @printf("        TotalAbsDiff = %12.6e\n", TotalAbsDiff)
    @printf("        MaxRelDiff   = %12.6e\n", MaxRelDiff)

    # Timing information
    @printf("\nElapsed time         = %10.2g (s)\n", elapsed_time)
    @printf("Grind time (us/z/c)  = %10.8g (per dom)  (%10.8g overall)\n", grindTime1, elapsed_time)
    @printf("FOM                  = %10.8g (z/s)\n\n", 1000.0 / grindTime2)
end
