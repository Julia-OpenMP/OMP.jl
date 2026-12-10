# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/advec_mom_driver.f90 (GPL-3.0-or-later)

function advec_mom_driver(tile::Int, which_vel::Int, direction::Int, sweep_number::Int)
    if use_fortran_kernels
        t = chunk.tiles[tile]
        f = t.field
        advec_mom_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
            which_vel == 1 ? f.xvel1 : f.yvel1,
            f.mass_flux_x, f.vol_flux_x, f.mass_flux_y, f.vol_flux_y, f.volume, f.density1,
            f.work_array1, f.work_array2, f.work_array3, f.work_array4,
            f.work_array5, f.work_array6, f.celldx, f.celldy,
            which_vel, sweep_number, direction)
    end
end
