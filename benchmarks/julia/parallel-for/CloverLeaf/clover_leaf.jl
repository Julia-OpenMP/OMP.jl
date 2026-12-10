# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/clover_leaf.f90 (GPL-3.0-or-later)
# Usage: clover_leaf.jl [input deck, default clover.in]; writes clover.out in the current directory.
using OMP
using Printf

for file in ("format.jl", "data.jl", "definitions.jl", "clover.jl", "report.jl", "timer.jl",
             "parse.jl", "read_input.jl", "initialise_chunk_kernel.jl", "initialise_chunk.jl",
             "build_field.jl", "update_tile_halo_kernel.jl", "update_tile_halo.jl",
             "update_halo_kernel.jl", "update_halo.jl", "ideal_gas_kernel.jl", "ideal_gas.jl",
             "start.jl", "generate_chunk_kernel.jl", "generate_chunk.jl", "initialise.jl",
             "field_summary_kernel.jl", "field_summary.jl", "viscosity_kernel.jl", "viscosity.jl",
             "calc_dt_kernel.jl", "calc_dt.jl", "timestep.jl", "accelerate_kernel.jl",
             "accelerate.jl", "revert_kernel.jl", "revert.jl", "PdV_kernel.jl", "PdV.jl",
             "flux_calc_kernel.jl", "flux_calc.jl", "advec_cell_kernel.jl", "advec_cell_driver.jl",
             "advec_mom_kernel.jl", "advec_mom_driver.jl", "advection.jl", "reset_field_kernel.jl",
             "reset_field.jl", "hydro.jl", "visit.jl")
    include(joinpath(@__DIR__, file))
end

function main(args::Vector{String})
    clover_init_comms()

    @pragma "omp parallel" begin
        if parallel.boss
            if omp_get_thread_num() == 0
                for io in (stdout, stderr)
                    write_list(io)
                    println(io, fa("Clover Version ", 15), ff(g_version, 8, 3))
                    println(io, fa("MPI Version", 18))
                    println(io, fa("OpenMP Version", 18))
                    println(io, fa("Task Count ", 14), fi(parallel.max_task, 6))
                    println(io, fa("Thread Count: ", 15), fi(omp_get_num_threads(), 5))
                    write_list(io)
                end
            end
        end
    end

    initialise(isempty(args) ? "clover.in" : args[1])

    hydro()
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
