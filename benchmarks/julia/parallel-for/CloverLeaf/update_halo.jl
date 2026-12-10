# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/update_halo.f90 (GPL-3.0-or-later)

function update_halo(fields::Vector{Int}, depth::Int)
    kernel_time = 0.0

    profiler_on && (kernel_time = timer())
    update_tile_halo(fields, depth)
    profiler_on && (profiler.tile_halo_exchange += timer() - kernel_time)
    profiler_on && (kernel_time = timer())
    clover_exchange(fields, depth)
    profiler_on && (profiler.mpi_halo_exchange += timer() - kernel_time)

    profiler_on && (kernel_time = timer())
    if chunk.chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE ||
       chunk.chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE ||
       chunk.chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE ||
       chunk.chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE

        if use_fortran_kernels
            for tile in 1:tiles_per_chunk
                t = chunk.tiles[tile]
                f = t.field
                update_halo_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                    chunk.chunk_neighbours, t.tile_neighbours,
                    f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed,
                    f.density1, f.energy1, f.xvel0, f.yvel0, f.xvel1, f.yvel1,
                    f.vol_flux_x, f.vol_flux_y, f.mass_flux_x, f.mass_flux_y,
                    fields, depth)
            end
        end
    end

    profiler_on && (profiler.self_halo_exchange += timer() - kernel_time)
end
