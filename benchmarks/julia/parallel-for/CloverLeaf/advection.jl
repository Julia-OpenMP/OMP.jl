# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/advection.f90 (GPL-3.0-or-later)

function advection()
    kernel_time = 0.0

    sweep_number = 1
    advect_x && (direction = g_xdir)
    !advect_x && (direction = g_ydir)
    xvel = g_xdir
    yvel = g_ydir

    fields = zeros(Int, NUM_FIELDS)
    fields[FIELD_ENERGY1] = 1
    fields[FIELD_DENSITY1] = 1
    fields[FIELD_VOL_FLUX_X] = 1
    fields[FIELD_VOL_FLUX_Y] = 1
    update_halo(fields, 2)

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        advec_cell_driver(tile, sweep_number, direction)
    end

    profiler_on && (profiler.cell_advection += timer() - kernel_time)

    fill!(fields, 0)
    fields[FIELD_DENSITY1] = 1
    fields[FIELD_ENERGY1] = 1
    fields[FIELD_XVEL1] = 1
    fields[FIELD_YVEL1] = 1
    fields[FIELD_MASS_FLUX_X] = 1
    fields[FIELD_MASS_FLUX_Y] = 1
    update_halo(fields, 2)

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        advec_mom_driver(tile, xvel, direction, sweep_number)
        advec_mom_driver(tile, yvel, direction, sweep_number)
    end

    profiler_on && (profiler.mom_advection += timer() - kernel_time)

    sweep_number = 2
    advect_x && (direction = g_ydir)
    !advect_x && (direction = g_xdir)

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        advec_cell_driver(tile, sweep_number, direction)
    end

    profiler_on && (profiler.cell_advection += timer() - kernel_time)

    fill!(fields, 0)
    fields[FIELD_DENSITY1] = 1
    fields[FIELD_ENERGY1] = 1
    fields[FIELD_XVEL1] = 1
    fields[FIELD_YVEL1] = 1
    fields[FIELD_MASS_FLUX_X] = 1
    fields[FIELD_MASS_FLUX_Y] = 1
    update_halo(fields, 2)

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        advec_mom_driver(tile, xvel, direction, sweep_number)
        advec_mom_driver(tile, yvel, direction, sweep_number)
    end

    profiler_on && (profiler.mom_advection += timer() - kernel_time)
end
