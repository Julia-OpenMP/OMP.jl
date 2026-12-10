# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/PdV.f90 (GPL-3.0-or-later)

function PdV(predict::Bool)
    global error_condition

    kernel_time = 0.0

    error_condition = 0  # Not used yet due to issue with OpenA reduction

    profiler_on && (kernel_time = timer())

    if use_fortran_kernels
        for tile in 1:tiles_per_chunk
            t = chunk.tiles[tile]
            f = t.field
            PdV_kernel(predict, t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, dt,
                f.xarea, f.yarea, f.volume, f.density0, f.density1, f.energy0, f.energy1,
                f.pressure, f.viscosity, f.xvel0, f.xvel1, f.yvel0, f.yvel1, f.work_array1)
        end
    end

    profiler_on && (profiler.PdV += timer() - kernel_time)

    error_condition == 1 && report_error("PdV", "error in PdV")

    if predict
        profiler_on && (kernel_time = timer())
        for tile in 1:tiles_per_chunk
            ideal_gas(tile, true)
        end

        profiler_on && (profiler.ideal_gas += timer() - kernel_time)

        fields = zeros(Int, NUM_FIELDS)
        fields[FIELD_PRESSURE] = 1
        update_halo(fields, 1)
    end

    if predict
        profiler_on && (kernel_time = timer())
        revert()
        profiler_on && (profiler.revert += timer() - kernel_time)
    end
end
