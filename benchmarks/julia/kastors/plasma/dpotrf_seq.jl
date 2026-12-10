# KASTORS plasma dpotrf_seq: port of kastors/plasma/src/time_dpotrf-task.c built without OpenMP (Makefile.am) (BSD-3-Clause)
const IBSIZE = false
include(joinpath(@__DIR__, "noomp.jl"))
include(noomp, joinpath(@__DIR__, "time_dpotrf-task.jl"))

main(args::Vector{String}) = kastors_main(args, run; msize = true, bsize = true, ibsize = IBSIZE, gflops = true)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
