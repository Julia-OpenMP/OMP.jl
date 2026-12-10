# KASTORS strassen_seq: port of kastors/strassen (Makefile.am: src/strassen.c, src/strassen-seq.c) (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)
const _OPENMP = false  # built without OpenMP
include(joinpath(@__DIR__, "strassen.jl"))

function main(args::Vector{String})
    srand_startup()
    kastors_main(args, run; msize = true, cutoff_size = true, cutoff_depth = true, openmp = false)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
