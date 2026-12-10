# KASTORS sparselu_taskdep: port of kastors/sparselu (Makefile.am: src/sparselu.c, src/sparselu-seq.c, src/sparselu-task-dep.c) (GPL-2.0-or-later)
const _OPENMP = true
include(joinpath(@__DIR__, "sparselu.jl"))
include(joinpath(@__DIR__, "sparselu-task-dep.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, smsize = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
