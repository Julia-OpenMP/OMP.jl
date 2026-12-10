# KASTORS plasma: port of kastors/plasma/src/time_dpotrf-task.c (BSD-3-Clause)
include(joinpath(@__DIR__, "plasma.jl"))

# See Lawn 41 page 120
_FMULS(M, N) = FMULS_POTRF(N)
_FADDS(M, N) = FADDS_POTRF(N)

include(joinpath(@__DIR__, "timing.jl"))

function RunTest(params::UserParameters)
    N = params.matrix_size
    NB = params.blocksize
    check = params.check
    uplo = PlasmaUpper
    check_res = 0.0

    # Allocate Data
    descA = PLASMA_Desc_Create(plasma_memalign(N * N), NB, NB, NB * NB, N, N, 0, 0, N, N)

    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdplgsy_quark(Float64(N), descA, UInt64(51))
    end

    # Save A for check
    A = check ? Vector{Float64}(undef, N * N) : Float64[]
    if check
        plasma_pdtile_to_lapack_quark(descA, A, N)
    end

    # PLASMA DPOSV
    t = -cWtime()
    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdpotrf_quark(uplo, descA)
    end
    t += cWtime()

    # Check the solution
    if check
        descB = PLASMA_Desc_Create(Vector{Float64}(undef, N), NB, NB, NB * NB, N, 1, 0, 0, N, 1)

        plasma_pdpltmg_seq(descB, UInt64(7672))
        B = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, B, N)

        PLASMA_dpotrs_Tile(uplo, descA, descB)

        X = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, X, N)

        check_res = d_check_solution(N, N, 1, A, N, B, X, N)
    end

    return check_res, t
end
