# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/generate_chunk.f90 (GPL-3.0-or-later)

function generate_chunk(tile::Int)
    state_density = [s.density for s in states]
    state_energy = [s.energy for s in states]
    state_xvel = [s.xvel for s in states]
    state_yvel = [s.yvel for s in states]
    state_xmin = [s.xmin for s in states]
    state_xmax = [s.xmax for s in states]
    state_ymin = [s.ymin for s in states]
    state_ymax = [s.ymax for s in states]
    state_radius = [s.radius for s in states]
    state_geometry = [s.geometry for s in states]

    if use_fortran_kernels
        t = chunk.tiles[tile]
        f = t.field
        generate_chunk_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
            f.vertexx, f.vertexy, f.cellx, f.celly, f.density0, f.energy0, f.xvel0, f.yvel0,
            number_of_states, state_density, state_energy, state_xvel, state_yvel,
            state_xmin, state_xmax, state_ymin, state_ymax, state_radius, state_geometry,
            g_rect, g_circ, g_point)
    end
end
