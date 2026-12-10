# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/initialise_chunk.f90 (GPL-3.0-or-later)

function initialise_chunk(tile::Int)
    t = chunk.tiles[tile]

    dx = (grid.xmax - grid.xmin) / Float32(grid.x_cells)
    dy = (grid.ymax - grid.ymin) / Float32(grid.y_cells)

    xmin = grid.xmin + dx * Float32(t.t_left - 1)

    ymin = grid.ymin + dy * Float32(t.t_bottom - 1)

    if use_fortran_kernels
        f = t.field
        initialise_chunk_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, xmin, ymin, dx, dy,
            f.vertexx, f.vertexdx, f.vertexy, f.vertexdy, f.cellx, f.celldx, f.celly, f.celldy,
            f.volume, f.xarea, f.yarea)
    end
end
