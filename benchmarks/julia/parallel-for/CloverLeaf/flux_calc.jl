# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/flux_calc.f90 (GPL-3.0-or-later)

function flux_calc()
    kernel_time = 0.0

    profiler_on && (kernel_time = timer())

    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            flux_calc_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, dt,
                f.xarea, f.yarea, f.xvel0, f.yvel0, f.xvel1, f.yvel1, f.vol_flux_x, f.vol_flux_y)
        end
    end

    profiler_on && (profiler.flux += timer() - kernel_time)
end
