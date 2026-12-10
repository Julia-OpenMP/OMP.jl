# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/accelerate.f90 (GPL-3.0-or-later)

function accelerate()
    kernel_time = 0.0

    profiler_on && (kernel_time = timer())

    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            accelerate_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, dt,
                f.xarea, f.yarea, f.volume, f.density0, f.pressure, f.viscosity,
                f.xvel0, f.yvel0, f.xvel1, f.yvel1)
        end
    end

    profiler_on && (profiler.acceleration += timer() - kernel_time)
end
