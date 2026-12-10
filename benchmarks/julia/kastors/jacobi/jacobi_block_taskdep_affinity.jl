# KASTORS jacobi_block_taskdep_affinity: port of kastors/jacobi (Makefile.am: src/poisson-aff.c, src/jacobi-block-task-dep-aff.c) (LGPL-2.0-or-later)
const _OPENMP = true
include(joinpath(@__DIR__, "poisson-aff.jl"))
include(joinpath(@__DIR__, "jacobi-block-task-dep-aff.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, bsize = true, titer = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
