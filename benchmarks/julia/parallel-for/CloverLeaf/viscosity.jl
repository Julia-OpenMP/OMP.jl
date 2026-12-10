# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/viscosity.f90 (GPL-3.0-or-later)

function viscosity()
    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            viscosity_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.celldx, f.celldy, f.density0, f.pressure, f.viscosity, f.xvel0, f.yvel0)
        end
    end
end
