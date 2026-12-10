# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/ideal_gas.f90 (GPL-3.0-or-later)

function ideal_gas(tile::Int, predict::Bool)
    t = chunk.tiles[tile]
    f = t.field
    if use_fortran_kernels
        if !predict
            ideal_gas_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.energy0, f.pressure, f.soundspeed)
        else
            ideal_gas_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density1, f.energy1, f.pressure, f.soundspeed)
        end
    end
end
