# KASTORS jacobi_block_for: port of kastors/jacobi (Makefile.am: src/poisson-for.c, src/jacobi-block-for.c) (LGPL-2.0-or-later)
const _OPENMP = true
include(joinpath(@__DIR__, "poisson-for.jl"))
include(joinpath(@__DIR__, "jacobi-block-for.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, bsize = true, titer = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
