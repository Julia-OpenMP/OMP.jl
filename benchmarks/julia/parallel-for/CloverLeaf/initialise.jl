# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/initialise.f90 (GPL-3.0-or-later)

function initialise(input::String)
    global g_out, g_in, step

    local uin::Vector{String}, tmp::Vector{String}

    if parallel.boss
        try
            g_out = open("clover.out", "w")
        catch
            report_error("initialise", "Error opening clover.out file.")
        end
    else
        g_out = stdout
    end

    @pragma "omp parallel" begin
        if parallel.boss
            if omp_get_thread_num() == 0
                write_list(g_out)
                println(g_out, fa("Clover Version ", 15), ff(g_version, 8, 3))
                println(g_out, fa("MPI Version", 18))
                println(g_out, fa("OpenMP Version", 18))
                println(g_out, fa("Task Count ", 14), fi(parallel.max_task, 6))
                println(g_out, fa("Thread Count: ", 15), fi(omp_get_num_threads(), 5))
                write_list(g_out)
                write_list(stdout, "Output file clover.out opened. All output will go there.")
            end
        end
    end

    if parallel.boss
        write_list(g_out, "Clover will run from the following input:-")
        write_list(g_out)
    end

    if parallel.boss
        if !isfile(input)
            open(input, "w") do out_unit
                println(out_unit, "*clover")
                println(out_unit, " state 1 density=0.2 energy=1.0")
                println(out_unit, " state 2 density=1.0 energy=2.5 geometry=rectangle xmin=0.0 xmax=5.0 ymin=0.0 ymax=2.0")
                println(out_unit, " x_cells=10")
                println(out_unit, " y_cells=2")
                println(out_unit, " xmin=0.0")
                println(out_unit, " ymin=0.0")
                println(out_unit, " xmax=10.0")
                println(out_unit, " ymax=2.0")
                println(out_unit, " initial_timestep=0.04")
                println(out_unit, " timestep_rise=1.5")
                println(out_unit, " max_timestep=0.04")
                println(out_unit, " end_time=3.0")
                println(out_unit, " test_problem 1")
                println(out_unit, "*endclover")
            end
        end
        uin = readlines(input)

        # clover.in.tmp
        tmp = String[]
        stat = parse_init(ParseUnit(uin), "")
        while true
            stat = parse_getline(-1)
            stat != 0 && break
            push!(tmp, line)
        end
    end

    g_in = ParseUnit(tmp)

    if parallel.boss
        for ltmp in uin
            println(g_out, rpad(first(ltmp, 100), 100))  # FMT='(a100)'
        end
    end

    if parallel.boss
        write_list(g_out)
        write_list(g_out, "Initialising and generating")
        write_list(g_out)
    end

    read_input()

    step = 0

    start()

    if parallel.boss
        write_list(g_out, "Starting the calculation")
    end
end
