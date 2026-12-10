# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/timestep.f90 (GPL-3.0-or-later)

function timestep()
    global dt, dtold, jdt, kdt

    kernel_time = 0.0
    dt_control = ""
    x_pos = y_pos = 0.0

    dt = g_big
    small = 0

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        ideal_gas(tile, false)
    end

    profiler_on && (profiler.ideal_gas += timer() - kernel_time)

    fields = zeros(Int, NUM_FIELDS)
    fields[FIELD_PRESSURE] = 1
    fields[FIELD_ENERGY0] = 1
    fields[FIELD_DENSITY0] = 1
    fields[FIELD_XVEL0] = 1
    fields[FIELD_YVEL0] = 1
    update_halo(fields, 1)

    profiler_on && (kernel_time = timer())
    viscosity()
    profiler_on && (profiler.viscosity += timer() - kernel_time)

    fill!(fields, 0)
    fields[FIELD_VISCOSITY] = 1
    update_halo(fields, 1)

    profiler_on && (kernel_time = timer())

    for tile in 1:tiles_per_chunk
        dtlp, dtl_control, xl_pos, yl_pos, jldt, kldt = calc_dt(tile)

        if dtlp <= dt
            dt = dtlp
            dt_control = dtl_control
            x_pos = xl_pos
            y_pos = yl_pos
            jdt = jldt
            kdt = kldt
        end
    end

    dt = min(dt, (dtold * dtrise), dtmax)

    profiler_on && (profiler.timestep += timer() - kernel_time)

    dt < dtmin && (small = 1)

    if parallel.boss
        if omp_get_thread_num() == 0
            s = " Step " * fi(step, 7) * " time " * ff(time, 11, 7) * " control " * fa(dt_control, 11) *
                " timestep  " * fpe(dt, 9, 2) * fi(jdt, 8) * "," * fi(kdt, 8) * " x " * fpe(x_pos, 9, 2) *
                " y " * fpe(y_pos, 9, 2)
            println(g_out, s)
            println(stderr, s)
        end
    end

    small == 1 && report_error("timestep", "small timestep")

    dtold = dt
end
