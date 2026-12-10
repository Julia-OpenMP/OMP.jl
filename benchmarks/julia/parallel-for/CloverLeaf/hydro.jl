# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/hydro.f90 (GPL-3.0-or-later)

function hydro()
    global step, advect_x, time, complete

    first_step = second_step = 0.0

    timerstart = timer()

    while true
        step_time = timer()

        step = step + 1

        timestep()

        PdV(true)

        accelerate()

        PdV(false)

        flux_calc()

        advection()

        reset_field()

        advect_x = !advect_x

        time = time + dt

        if summary_frequency != 0
            step % summary_frequency == 0 && field_summary()
        end
        if visit_frequency != 0
            step % visit_frequency == 0 && visit()
        end

        step == 1 && (first_step = timer() - step_time)
        step == 2 && (second_step = timer() - step_time)

        if time + g_small > end_time || step >= end_step
            complete = true
            field_summary()
            visit_frequency != 0 && visit()

            wall_clock = timer() - timerstart
            if parallel.boss
                write_list(g_out)
                write_list(g_out, "Calculation complete")
                write_list(g_out, "Clover is finishing")
                write_list(g_out, "Wall clock ", wall_clock)
                write_list(g_out, "First step overhead", first_step - second_step)
                write_list(stderr, "Wall clock ", wall_clock)
                write_list(stderr, "First step overhead", first_step - second_step)
            end

            if profiler_on
                # single task: the allgathered maxima are the local values
                p = profiler
                kernel_total = p.timestep + p.ideal_gas + p.viscosity + p.PdV +
                               p.revert + p.acceleration + p.flux + p.cell_advection +
                               p.mom_advection + p.reset + p.summary + p.visit +
                               p.tile_halo_exchange + p.self_halo_exchange + p.mpi_halo_exchange
                if parallel.boss
                    pr(name, x) = println(g_out, fa(name, 23), ff(x, 16, 4), ff(100.0 * (x / wall_clock), 16, 4))
                    write_list(g_out)
                    println(g_out, fa("Profiler Output                 Time            Percentage", 58))
                    pr("Timestep              :", p.timestep)
                    pr("Ideal Gas             :", p.ideal_gas)
                    pr("Viscosity             :", p.viscosity)
                    pr("PdV                   :", p.PdV)
                    pr("Revert                :", p.revert)
                    pr("Acceleration          :", p.acceleration)
                    pr("Fluxes                :", p.flux)
                    pr("Cell Advection        :", p.cell_advection)
                    pr("Momentum Advection    :", p.mom_advection)
                    pr("Reset                 :", p.reset)
                    pr("Summary               :", p.summary)
                    pr("Visit                 :", p.visit)
                    pr("Tile Halo Exchange    :", p.tile_halo_exchange)
                    pr("Self Halo Exchange    :", p.self_halo_exchange)
                    pr("MPI Halo Exchange     :", p.mpi_halo_exchange)
                    pr("Total                 :", kernel_total)
                    println(g_out, fa("The Rest              :", 23), ff(wall_clock - kernel_total, 16, 4),
                        ff(100.0 * (wall_clock - kernel_total) / wall_clock, 16, 4))
                end
            end

            clover_finalize()

            break
        end

        if parallel.boss
            wall_clock = timer() - timerstart
            step_clock = timer() - step_time
            write_list(g_out, "Wall clock ", wall_clock)
            write_list(stderr, "Wall clock ", wall_clock)
            cells = Float64(grid.x_cells * grid.y_cells)
            rstep = Float64(step)
            grind_time = wall_clock / (rstep * cells)
            step_grind = step_clock / cells
            write_list(stderr, "Average time per cell ", grind_time)
            write_list(g_out, "Average time per cell ", grind_time)
            write_list(stderr, "Step time per cell    ", step_grind)
            write_list(g_out, "Step time per cell    ", step_grind)
        end
    end
end
