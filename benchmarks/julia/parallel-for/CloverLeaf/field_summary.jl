# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/field_summary.f90 (GPL-3.0-or-later)

function field_summary()
    kernel_time = 0.0

    if parallel.boss
        write_list(g_out)
        write_list(g_out, "Time ", time)
        println(g_out, fa("           ", 13), fa("Volume", 16), fa("Mass", 16), fa("Density", 16),
            fa("Pressure", 16), fa("Internal Energy", 16), fa("Kinetic Energy", 16),
            fa("Total Energy", 16))
    end

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        ideal_gas(tile, false)
    end
    profiler_on && (profiler.ideal_gas += timer() - kernel_time)

    profiler_on && (kernel_time = timer())
    t_vol = 0.0
    t_mass = 0.0
    t_ie = 0.0
    t_ke = 0.0
    t_press = 0.0
    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            vol, mass, ie, ke, press = field_summary_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.volume, f.density0, f.energy0, f.pressure, f.xvel0, f.yvel0)
            t_vol = t_vol + vol
            t_mass = t_mass + mass
            t_ie = t_ie + ie
            t_ke = t_ke + ke
            t_press = t_press + press
        end
    end
    vol = t_vol
    ie = t_ie
    ke = t_ke
    mass = t_mass
    press = t_press

    profiler_on && (profiler.summary += timer() - kernel_time)

    if parallel.boss
        if omp_get_thread_num() == 0
            println(g_out, fa(" step:", 6), fi(step, 7), fe(vol, 16, 4), fe(mass, 16, 4),
                fe(mass / vol, 16, 4), fe(press / vol, 16, 4), fe(ie, 16, 4), fe(ke, 16, 4),
                fe(ie + ke, 16, 4))
            write_list(g_out)
        end
    end

    if complete
        if parallel.boss
            if omp_get_thread_num() == 0
                if test_problem >= 1
                    qa_diff = NaN  # uninitialized in the Fortran
                    test_problem == 1 && (qa_diff = abs((100.0 * (ke / 1.82280367310258)) - 100.0))
                    test_problem == 2 && (qa_diff = abs((100.0 * (ke / 1.19316898756307)) - 100.0))
                    test_problem == 3 && (qa_diff = abs((100.0 * (ke / 2.58984003503994)) - 100.0))
                    test_problem == 4 && (qa_diff = abs((100.0 * (ke / 0.307475452287895)) - 100.0))
                    test_problem == 5 && (qa_diff = abs((100.0 * (ke / 4.85350315783719)) - 100.0))
                    report = "Test problem" * fi(test_problem, 4) * " is within" * fe(qa_diff, 16, 7) *
                             "% of the expected solution"
                    println(stdout, report)
                    println(g_out, report)
                    if qa_diff < 0.001
                        write_list(stdout, "This test is considered PASSED")
                        write_list(g_out, "This test is considered PASSED")
                    else
                        write_list(stdout, "This test is considered NOT PASSED")
                        write_list(g_out, "This is test is considered NOT PASSED")
                    end
                end
            end
        end
    end
end
