# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/update_tile_halo.f90 (GPL-3.0-or-later)

function update_tile_halo(fields::Vector{Int}, depth::Int)
    for tile in 1:tiles_per_chunk
        t_up = chunk.tiles[tile].tile_neighbours[TILE_TOP]
        t_down = chunk.tiles[tile].tile_neighbours[TILE_BOTTOM]

        t = chunk.tiles[tile]
        f = t.field
        if t_up != EXTERNAL_TILE
            n = chunk.tiles[t_up]
            g = n.field
            update_tile_halo_t_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed,
                f.density1, f.energy1, f.xvel0, f.yvel0, f.xvel1, f.yvel1,
                f.vol_flux_x, f.vol_flux_y, f.mass_flux_x, f.mass_flux_y,
                n.t_xmin, n.t_xmax, n.t_ymin, n.t_ymax,
                g.density0, g.energy0, g.pressure, g.viscosity, g.soundspeed,
                g.density1, g.energy1, g.xvel0, g.yvel0, g.xvel1, g.yvel1,
                g.vol_flux_x, g.vol_flux_y, g.mass_flux_x, g.mass_flux_y,
                fields, depth)
        end

        if t_down != EXTERNAL_TILE
            n = chunk.tiles[t_down]
            g = n.field
            update_tile_halo_b_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed,
                f.density1, f.energy1, f.xvel0, f.yvel0, f.xvel1, f.yvel1,
                f.vol_flux_x, f.vol_flux_y, f.mass_flux_x, f.mass_flux_y,
                n.t_xmin, n.t_xmax, n.t_ymin, n.t_ymax,
                g.density0, g.energy0, g.pressure, g.viscosity, g.soundspeed,
                g.density1, g.energy1, g.xvel0, g.yvel0, g.xvel1, g.yvel1,
                g.vol_flux_x, g.vol_flux_y, g.mass_flux_x, g.mass_flux_y,
                fields, depth)
        end
    end

    for tile in 1:tiles_per_chunk
        t_left = chunk.tiles[tile].tile_neighbours[TILE_LEFT]
        t_right = chunk.tiles[tile].tile_neighbours[TILE_RIGHT]

        t = chunk.tiles[tile]
        f = t.field
        if t_left != EXTERNAL_TILE
            n = chunk.tiles[t_left]
            g = n.field
            update_tile_halo_l_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed,
                f.density1, f.energy1, f.xvel0, f.yvel0, f.xvel1, f.yvel1,
                f.vol_flux_x, f.vol_flux_y, f.mass_flux_x, f.mass_flux_y,
                n.t_xmin, n.t_xmax, n.t_ymin, n.t_ymax,
                g.density0, g.energy0, g.pressure, g.viscosity, g.soundspeed,
                g.density1, g.energy1, g.xvel0, g.yvel0, g.xvel1, g.yvel1,
                g.vol_flux_x, g.vol_flux_y, g.mass_flux_x, g.mass_flux_y,
                fields, depth)
        end

        if t_right != EXTERNAL_TILE
            n = chunk.tiles[t_right]
            g = n.field
            update_tile_halo_r_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed,
                f.density1, f.energy1, f.xvel0, f.yvel0, f.xvel1, f.yvel1,
                f.vol_flux_x, f.vol_flux_y, f.mass_flux_x, f.mass_flux_y,
                n.t_xmin, n.t_xmax, n.t_ymin, n.t_ymax,
                g.density0, g.energy0, g.pressure, g.viscosity, g.soundspeed,
                g.density1, g.energy1, g.xvel0, g.yvel0, g.xvel1, g.yvel1,
                g.vol_flux_x, g.vol_flux_y, g.mass_flux_x, g.mass_flux_y,
                fields, depth)
        end
    end
end
