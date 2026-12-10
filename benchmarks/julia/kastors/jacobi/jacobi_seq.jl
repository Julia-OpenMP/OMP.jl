# KASTORS jacobi_seq: port of kastors/jacobi (Makefile.am: src/poisson-for.c, src/jacobi-seq.c) (LGPL-2.0-or-later)
const _OPENMP = false  # built without OpenMP
include(joinpath(@__DIR__, "poisson-for.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, bsize = true, titer = true, openmp = false)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
