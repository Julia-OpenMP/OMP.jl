# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/advec_cell_driver.f90 (GPL-3.0-or-later)

function advec_cell_driver(tile::Int, sweep_number::Int, dir::Int)
    if use_fortran_kernels
        t = chunk.tiles[tile]
        f = t.field
        advec_cell_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, dir, sweep_number,
            f.vertexdx, f.vertexdy, f.volume, f.density1, f.energy1,
            f.mass_flux_x, f.vol_flux_x, f.mass_flux_y, f.vol_flux_y,
            f.work_array1, f.work_array2, f.work_array3, f.work_array4,
            f.work_array5, f.work_array6, f.work_array7)
    end
end
