# KASTORS sparselu_task: port of kastors/sparselu (Makefile.am: src/sparselu.c, src/sparselu-seq.c, src/sparselu-task.c) (GPL-2.0-or-later)
const _OPENMP = true
include(joinpath(@__DIR__, "sparselu.jl"))
include(joinpath(@__DIR__, "sparselu-task.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, smsize = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
