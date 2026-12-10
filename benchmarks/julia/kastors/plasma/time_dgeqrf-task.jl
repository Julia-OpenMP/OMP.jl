# KASTORS plasma: port of kastors/plasma/src/time_dgeqrf-task.c (BSD-3-Clause)
include(joinpath(@__DIR__, "plasma.jl"))

# See Lawn 41 page 120
_FMULS(M, N) = FMULS_GEQRF(M, N)
_FADDS(M, N) = FADDS_GEQRF(M, N)

include(joinpath(@__DIR__, "timing.jl"))

function RunTest(params::UserParameters)
    N = params.matrix_size
    IB = params.iblocksize
    NB = params.blocksize
    check = params.check
    check_res = 0.0

    # Allocate Data
    descA = PLASMA_Desc_Create(plasma_memalign(N * N), NB, NB, NB * NB, N, N, 0, 0, N, N)

    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdpltmg_quark(descA, UInt64(5373))
    end

    # Save A for check
    A = check ? Vector{Float64}(undef, N * N) : Float64[]
    if check
        plasma_pdtile_to_lapack_quark(descA, A, N)
    end

    # Allocate Workspace
    descT = plasma_alloc_ibnb_tile(N, N, IB, NB)

    # Do the computations
    t = -cWtime()
    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdgeqrf_quark(descA, descT, IB)
    end
    t += cWtime()

    # Check the solution
    if check
        # Allocate B for check
        descB = PLASMA_Desc_Create(Vector{Float64}(undef, N), NB, NB, NB * NB, N, 1, 0, 0, N, 1)

        # Initialize and save B
        plasma_pdpltmg_seq(descB, UInt64(2264))
        B = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, B, N)

        # Compute the solution
        PLASMA_dgeqrs_Tile(descA, descT, descB, IB)

        # Copy solution to X
        X = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, X, N)

        check_res = d_check_solution(N, N, 1, A, N, B, X, N)
    end

    return check_res, t
end
