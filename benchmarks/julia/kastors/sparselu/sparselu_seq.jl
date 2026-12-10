# KASTORS sparselu_seq: port of kastors/sparselu (Makefile.am: src/sparselu.c, src/sparselu-seq.c) (GPL-2.0-or-later)
const _OPENMP = false  # built without OpenMP
include(joinpath(@__DIR__, "sparselu.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, smsize = true, openmp = false)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
