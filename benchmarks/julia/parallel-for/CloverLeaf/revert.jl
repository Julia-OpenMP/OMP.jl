# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/revert.f90 (GPL-3.0-or-later)

function revert()
    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            revert_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.density1, f.energy0, f.energy1)
        end
    end
end
