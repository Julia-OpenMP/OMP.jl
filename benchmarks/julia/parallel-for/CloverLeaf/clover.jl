# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/clover.f90 (GPL-3.0-or-later)
# Single process: the MPI no-ops (barrier, sum, min, max, allgather, check_error) are dropped and
# the chunk communication buffers are not allocated.

function clover_abort()
    exit(1)  # the OpenMP-only Fortran continues (MPI_Abort removed)
end

function clover_finalize()
    close(g_out)
    flush(stderr)
    flush(stdout)
end

function clover_init_comms()
    rank = 0
    size = 1

    parallel.parallel = true
    parallel.task = rank

    if rank == 0
        parallel.boss = true
    end

    parallel.boss_task = 0
    parallel.max_task = size
end

clover_get_num_chunks() = parallel.max_task

function clover_decompose(x_cells::Int, y_cells::Int)
    local left::Int, right::Int, bottom::Int, top::Int

    mesh_ratio = Float64(Float32(x_cells) / Float32(y_cells))

    chunk_x = number_of_chunks
    chunk_y = 1

    split_found = 0
    for c in 1:number_of_chunks
        if number_of_chunks % c == 0
            factor_x = Float64(number_of_chunks / Float32(c))
            factor_y = Float64(c)
            if factor_x / factor_y <= mesh_ratio
                chunk_y = c
                chunk_x = number_of_chunks ÷ c
                split_found = 1
                break
            end
        end
    end

    if split_found == 0 || chunk_y == number_of_chunks
        if mesh_ratio >= 1.0
            chunk_x = number_of_chunks
            chunk_y = 1
        else
            chunk_x = 1
            chunk_y = number_of_chunks
        end
    end

    delta_x = x_cells ÷ chunk_x
    delta_y = y_cells ÷ chunk_y
    mod_x = x_cells % chunk_x
    mod_y = y_cells % chunk_y

    add_x_prev = 0
    add_y_prev = 0
    cnk = 1
    for cy in 1:chunk_y
        for cx in 1:chunk_x
            add_x = 0
            add_y = 0
            cx <= mod_x && (add_x = 1)
            cy <= mod_y && (add_y = 1)

            if cnk == parallel.task + 1
                left = (cx - 1) * delta_x + 1 + add_x_prev
                right = left + delta_x - 1 + add_x
                bottom = (cy - 1) * delta_y + 1 + add_y_prev
                top = bottom + delta_y - 1 + add_y

                chunk.chunk_neighbours[CHUNK_LEFT] = chunk_x * (cy - 1) + cx - 1
                chunk.chunk_neighbours[CHUNK_RIGHT] = chunk_x * (cy - 1) + cx + 1
                chunk.chunk_neighbours[CHUNK_BOTTOM] = chunk_x * (cy - 2) + cx
                chunk.chunk_neighbours[CHUNK_TOP] = chunk_x * cy + cx

                cx == 1 && (chunk.chunk_neighbours[CHUNK_LEFT] = EXTERNAL_FACE)
                cx == chunk_x && (chunk.chunk_neighbours[CHUNK_RIGHT] = EXTERNAL_FACE)
                cy == 1 && (chunk.chunk_neighbours[CHUNK_BOTTOM] = EXTERNAL_FACE)
                cy == chunk_y && (chunk.chunk_neighbours[CHUNK_TOP] = EXTERNAL_FACE)
            end

            cx <= mod_x && (add_x_prev += 1)
            cnk += 1
        end
        add_x_prev = 0
        cy <= mod_y && (add_y_prev += 1)
    end

    if parallel.boss
        write_list(g_out)
        write_list(g_out, "Mesh ratio of ", mesh_ratio)
        write_list(g_out, "Decomposing the mesh into ", chunk_x, " by ", chunk_y, " chunks")
        write_list(g_out, "Decomposing the chunk with ", tiles_per_chunk, " tiles")
        write_list(g_out)
    end

    return left, right, bottom, top
end

function clover_tile_decompose(chunk_x_cells::Int, chunk_y_cells::Int)
    # INTEGER chunk_mesh_ratio, factor_x, factor_y: truncated default-real quotients
    chunk_mesh_ratio = trunc(Int, Float32(chunk_x_cells) / Float32(chunk_y_cells))

    tile_x = tiles_per_chunk
    tile_y = 1

    split_found = 0
    for t in 1:tiles_per_chunk
        if tiles_per_chunk % t == 0
            factor_x = trunc(Int, tiles_per_chunk / Float32(t))
            factor_y = t
            if factor_x ÷ factor_y <= chunk_mesh_ratio
                tile_y = t
                tile_x = tiles_per_chunk ÷ t
                split_found = 1
                break
            end
        end
    end

    if split_found == 0 || tile_y == tiles_per_chunk
        if chunk_mesh_ratio >= 1.0
            tile_x = tiles_per_chunk
            tile_y = 1
        else
            tile_x = 1
            tile_y = tiles_per_chunk
        end
    end

    chunk_delta_x = chunk_x_cells ÷ tile_x
    chunk_delta_y = chunk_y_cells ÷ tile_y
    chunk_mod_x = chunk_x_cells % tile_x
    chunk_mod_y = chunk_y_cells % tile_y

    add_x_prev = 0
    add_y_prev = 0
    tile = 1
    for ty in 1:tile_y
        for tx in 1:tile_x
            add_x = 0
            add_y = 0
            tx <= chunk_mod_x && (add_x = 1)
            ty <= chunk_mod_y && (add_y = 1)

            left = chunk.left + (tx - 1) * chunk_delta_x + add_x_prev
            right = left + chunk_delta_x - 1 + add_x
            bottom = chunk.bottom + (ty - 1) * chunk_delta_y + add_y_prev
            top = bottom + chunk_delta_y - 1 + add_y

            t = chunk.tiles[tile]
            t.tile_neighbours[TILE_LEFT] = tile_x * (ty - 1) + tx - 1
            t.tile_neighbours[TILE_RIGHT] = tile_x * (ty - 1) + tx + 1
            t.tile_neighbours[TILE_BOTTOM] = tile_x * (ty - 2) + tx
            t.tile_neighbours[TILE_TOP] = tile_x * ty + tx

            fill!(t.external_tile_mask, 0)

            if tx == 1
                t.tile_neighbours[TILE_LEFT] = EXTERNAL_TILE
                t.external_tile_mask[TILE_LEFT] = 1
            end
            if tx == tile_x
                t.tile_neighbours[TILE_RIGHT] = EXTERNAL_TILE
                t.external_tile_mask[TILE_RIGHT] = 1
            end
            if ty == 1
                t.tile_neighbours[TILE_BOTTOM] = EXTERNAL_TILE
                t.external_tile_mask[TILE_BOTTOM] = 1
            end
            if ty == tile_y
                t.tile_neighbours[TILE_TOP] = EXTERNAL_TILE
                t.external_tile_mask[TILE_TOP] = 1
            end

            tx <= chunk_mod_x && (add_x_prev += 1)

            t.t_xmin = 1
            t.t_xmax = right - left + 1
            t.t_ymin = 1
            t.t_ymax = top - bottom + 1

            t.t_left = left
            t.t_right = right
            t.t_top = top
            t.t_bottom = bottom

            tile += 1
        end
        add_x_prev = 0
        ty <= chunk_mod_y && (add_y_prev += 1)
    end
end

# A single chunk has only external faces: nothing to pack, send or unpack
clover_exchange(fields::Vector{Int}, depth::Int) = nothing
