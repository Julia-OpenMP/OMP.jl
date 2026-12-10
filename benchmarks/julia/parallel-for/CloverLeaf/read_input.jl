# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/read_input.f90 (GPL-3.0-or-later)

function read_input()
    global test_problem, number_of_states, states, end_time, end_step, complete
    global visit_frequency, summary_frequency, tiles_per_chunk
    global dtinit, dtmax, dtmin, dtrise, dtc_safe, dtu_safe, dtv_safe, dtdiv_safe
    global use_fortran_kernels, use_C_kernels, use_OA_kernels, profiler_on

    test_problem = 0

    state_max = 0

    grid.xmin = 0.0
    grid.ymin = 0.0
    grid.xmax = 100.0
    grid.ymax = 100.0

    grid.x_cells = 10
    grid.y_cells = 10

    end_time = 10.0
    end_step = g_ibig
    complete = false

    visit_frequency = 0
    summary_frequency = 10

    tiles_per_chunk = 1

    dtinit = 0.1
    dtmax = 1.0
    dtmin = 0.0000001
    dtrise = 1.5
    dtc_safe = 0.7
    dtu_safe = 0.5
    dtv_safe = 0.5
    dtdiv_safe = 0.7

    use_fortran_kernels = true
    use_C_kernels = false
    use_OA_kernels = false
    profiler_on = false
    for f in fieldnames(ProfilerType)
        setfield!(profiler, f, 0.0)
    end

    parallel.boss && write_list(g_out, "Reading input file")
    parallel.boss && write_list(g_out)

    stat = parse_init(g_in, "*clover")

    while true
        stat = parse_getline(dummy)
        stat != 0 && break
        while true
            word = parse_getword(false)
            word == "" && break
            if word == "state"
                state_max = max(state_max, parse_getival(parse_getword(true)))
                break
            end
        end
    end

    number_of_states = state_max

    number_of_states < 1 && report_error("read_input", "No states defined.")

    stat = parse_init(g_in, "*clover")

    states = [StateType() for _ in 1:number_of_states]

    e124(name, x) = println(g_out, " ", fa(name, 25), fe(x, 12, 4))  # (1x,a25,e12.4)
    i12(name, i) = println(g_out, " ", fa(name, 25), fi(i, 12))  # (1x,a25,i12)

    while true
        stat = parse_getline(dummy)

        stat != 0 && break

        while true
            word = parse_getword(false)

            word == "" && break
            if word == "initial_timestep"
                dtinit = parse_getrval(parse_getword(true))
                parallel.boss && e124("initial_timestep ", dtinit)
            elseif word == "max_timestep"
                dtmax = parse_getrval(parse_getword(true))
                parallel.boss && e124("max_timestep", dtinit)
            elseif word == "timestep_rise"
                dtrise = parse_getrval(parse_getword(true))
                parallel.boss && e124("timestep_rise", dtrise)
            elseif word == "end_time"
                end_time = parse_getrval(parse_getword(true))
                parallel.boss && e124("end_time", end_time)
            elseif word == "end_step"
                end_step = parse_getival(parse_getword(true))
                parallel.boss && i12("end_step", end_step)
            elseif word == "xmin"
                grid.xmin = parse_getrval(parse_getword(true))
                parallel.boss && e124("xmin", grid.xmin)
            elseif word == "xmax"
                grid.xmax = parse_getrval(parse_getword(true))
                parallel.boss && e124("xmax", grid.xmax)
            elseif word == "ymin"
                grid.ymin = parse_getrval(parse_getword(true))
                parallel.boss && e124("ymin", grid.ymin)
            elseif word == "ymax"
                grid.ymax = parse_getrval(parse_getword(true))
                parallel.boss && e124("ymax", grid.ymax)
            elseif word == "x_cells"
                grid.x_cells = parse_getival(parse_getword(true))
                parallel.boss && i12("x_cells", grid.x_cells)
            elseif word == "y_cells"
                grid.y_cells = parse_getival(parse_getword(true))
                parallel.boss && i12("y_cells", grid.y_cells)
            elseif word == "visit_frequency"
                visit_frequency = parse_getival(parse_getword(true))
                parallel.boss && i12("visit_frequency", visit_frequency)
            elseif word == "summary_frequency"
                summary_frequency = parse_getival(parse_getword(true))
                parallel.boss && i12("summary_frequency", summary_frequency)
            elseif word == "tiles_per_chunk"
                tiles_per_chunk = parse_getival(parse_getword(true))
                parallel.boss && i12("tiles_per_chunk", tiles_per_chunk)
            elseif word == "tiles_per_problem"
                tiles_per_chunk = parse_getival(parse_getword(true)) ÷ parallel.max_task
                parallel.boss && i12("tiles_per_chunk", tiles_per_chunk)
            elseif word == "use_fortran_kernels"
                use_fortran_kernels = true
                use_C_kernels = false
                use_OA_kernels = false
            elseif word == "use_c_kernels"
                use_fortran_kernels = false
                use_C_kernels = true
                use_OA_kernels = false
            elseif word == "use_oa_kernels"
                use_fortran_kernels = false
                use_C_kernels = false
                use_OA_kernels = true
            elseif word == "profiler_on"
                profiler_on = true
                parallel.boss && println(g_out, " ", fa("Profiler on", 25))
            elseif word == "test_problem"
                test_problem = parse_getival(parse_getword(true))
                parallel.boss && i12("test_problem", test_problem)
            elseif word == "state"
                state = parse_getival(parse_getword(true))

                parallel.boss && write_list(g_out, "Reading specification for state ", state)
                states[state].defined && report_error("read_input", "State defined twice.")
                parallel.boss && write_list(g_out)

                st = states[state]
                st.defined = true
                while true
                    word = parse_getword(false)
                    word == "" && break

                    if word == "xvel"
                        st.xvel = parse_getrval(parse_getword(true))
                        parallel.boss && e124("xvel ", st.xvel)
                    elseif word == "yvel"
                        st.yvel = parse_getrval(parse_getword(true))
                        parallel.boss && e124("yvel ", st.yvel)
                    elseif word == "xmin"
                        st.xmin = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state xmin ", st.xmin)
                    elseif word == "ymin"
                        st.ymin = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state ymin ", st.ymin)
                    elseif word == "xmax"
                        st.xmax = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state xmax ", st.xmax)
                    elseif word == "ymax"
                        st.ymax = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state ymax ", st.ymax)
                    elseif word == "radius"
                        st.radius = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state radius ", st.radius)
                    elseif word == "density"
                        st.density = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state density ", st.density)
                    elseif word == "energy"
                        st.energy = parse_getrval(parse_getword(true))
                        parallel.boss && e124("state energy ", st.energy)
                    elseif word == "geometry"
                        word = rstrip(parse_getword(true))
                        if word == "rectangle"
                            st.geometry = g_rect
                            parallel.boss && println(g_out, " ", fa("state geometry rectangular", 26))
                        elseif word == "circle"
                            st.geometry = g_circ
                            parallel.boss && println(g_out, " ", fa("state geometry circular", 25))
                        elseif word == "point"
                            st.geometry = g_point
                            parallel.boss && println(g_out, " ", fa("state geometry point", 25))
                        end
                    end
                end
                parallel.boss && write_list(g_out)
            end
        end
    end

    if parallel.boss
        write_list(g_out)
        if use_fortran_kernels
            println(g_out, " ", fa("Using Fortran Kernels", 25))
        elseif use_C_kernels
            println(g_out, " ", fa("Using C Kernels", 25))
        elseif use_OA_kernels
            println(g_out, " ", fa("Using OpenAcc Kernels", 25))
        end
        write_list(g_out)
        write_list(g_out, "Input read finished.")
        write_list(g_out)
    end

    use_C_kernels && report_error("read_input", "The C kernels are not ported.")

    dx = (grid.xmax - grid.xmin) / Float32(grid.x_cells)
    dy = (grid.ymax - grid.ymin) / Float32(grid.y_cells)
    for n in 2:number_of_states
        states[n].xmin = states[n].xmin + (dx / 100.0)
        states[n].ymin = states[n].ymin + (dy / 100.0)
        states[n].xmax = states[n].xmax - (dx / 100.0)
        states[n].ymax = states[n].ymax - (dy / 100.0)
    end
end
