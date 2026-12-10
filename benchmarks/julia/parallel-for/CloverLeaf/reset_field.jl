# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/reset_field.f90 (GPL-3.0-or-later)

function reset_field()
    kernel_time = 0.0

    profiler_on && (kernel_time = timer())

    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            reset_field_kernel(t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax,
                f.density0, f.density1, f.energy0, f.energy1, f.xvel0, f.xvel1, f.yvel0, f.yvel1)
        end
    end

    profiler_on && (profiler.reset += timer() - kernel_time)
end
