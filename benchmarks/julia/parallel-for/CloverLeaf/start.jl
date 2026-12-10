# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/start.f90 (GPL-3.0-or-later)

function start()
    global time, step, dtold, dt, number_of_chunks, advect_x, profiler_on

    if parallel.boss
        write_list(g_out, "Setting up initial geometry")
        write_list(g_out)
    end

    time = 0.0
    step = 0
    dtold = dtinit
    dt = dtinit

    number_of_chunks = clover_get_num_chunks()

    left, right, bottom, top = clover_decompose(grid.x_cells, grid.y_cells)

    chunk.task = parallel.task

    x_cells = right - left + 1
    y_cells = top - bottom + 1

    chunk.left = left
    chunk.bottom = bottom
    chunk.right = right
    chunk.top = top
    chunk.left_boundary = 1
    chunk.bottom_boundary = 1
    chunk.right_boundary = grid.x_cells
    chunk.top_boundary = grid.y_cells
    chunk.x_min = 1
    chunk.y_min = 1
    chunk.x_max = x_cells
    chunk.y_max = y_cells

    chunk.tiles = [TileType() for _ in 1:tiles_per_chunk]

    clover_tile_decompose(x_cells, y_cells)

    build_field()

    if parallel.boss
        write_list(g_out, "Generating chunks")
    end

    for tile in 1:tiles_per_chunk
        initialise_chunk(tile)
        generate_chunk(tile)
    end

    advect_x = true

    profiler_off = profiler_on
    profiler_on = false

    for tile in 1:tiles_per_chunk
        ideal_gas(tile, false)
    end

    fields = zeros(Int, NUM_FIELDS)
    fields[FIELD_DENSITY0] = 1
    fields[FIELD_ENERGY0] = 1
    fields[FIELD_PRESSURE] = 1
    fields[FIELD_VISCOSITY] = 1
    fields[FIELD_DENSITY1] = 1
    fields[FIELD_ENERGY1] = 1
    fields[FIELD_XVEL0] = 1
    fields[FIELD_YVEL0] = 1
    fields[FIELD_XVEL1] = 1
    fields[FIELD_YVEL1] = 1

    update_halo(fields, 2)

    if parallel.boss
        write_list(g_out)
        write_list(g_out, "Problem initialised and generated")
    end

    field_summary()

    visit_frequency != 0 && visit()

    profiler_on = profiler_off
end
