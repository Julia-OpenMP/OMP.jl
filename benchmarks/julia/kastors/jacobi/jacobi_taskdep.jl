# KASTORS jacobi_taskdep: port of kastors/jacobi (Makefile.am: src/poisson-task.c, src/jacobi-task-dep.c) (LGPL-2.0-or-later)
const _OPENMP = true
include(joinpath(@__DIR__, "poisson-task.jl"))
include(joinpath(@__DIR__, "jacobi-task-dep.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, bsize = true, titer = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
