# KASTORS strassen_taskdep: port of kastors/strassen (Makefile.am: src/strassen.c, src/strassen-seq.c, src/strassen-task-dep.c) (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)
const _OPENMP = true
include(joinpath(@__DIR__, "strassen.jl"))
include(joinpath(@__DIR__, "strassen-task-dep.jl"))

function main(args::Vector{String})
    srand_startup()
    kastors_main(args, run; msize = true, cutoff_size = true, cutoff_depth = true)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
