# KASTORS plasma: port of kastors/plasma/src/time_dgetrf-task.c (BSD-3-Clause)
include(joinpath(@__DIR__, "plasma.jl"))

# See Lawn 41 page 120
_FMULS(M, N) = FMULS_GETRF(M, N)
_FADDS(M, N) = FADDS_GETRF(M, N)

include(joinpath(@__DIR__, "timing.jl"))

function RunTest(params::UserParameters)
    N = params.matrix_size
    NB = params.blocksize
    check = params.check
    check_res = 0.0

    # Allocate Data
    descA = PLASMA_Desc_Create(plasma_memalign(N * N), NB, NB, NB * NB, N, N, 0, 0, N, N)

    piv = Vector{Cint}(undef, N)

    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdpltmg_quark(descA, UInt64(3456))
    end

    # Save AT in lapack layout for check
    A = check ? Vector{Float64}(undef, N * N) : Float64[]
    if check
        plasma_pdtile_to_lapack_quark(descA, A, N)
    end

    t = -cWtime()
    @pragma "omp parallel" begin
        @pragma "omp masked" plasma_pdgetrf_rectil_quark(descA, piv)
    end
    t += cWtime()

    # Check the solution
    if check
        descB = PLASMA_Desc_Create(Vector{Float64}(undef, N), NB, NB, NB * NB, N, 1, 0, 0, N, 1)

        plasma_pdpltmg_seq(descB, UInt64(7732))
        b = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, b, N)

        PLASMA_dgetrs_Tile(PlasmaNoTrans, descA, piv, descB)

        x = Vector{Float64}(undef, N)
        plasma_pdtile_to_lapack_quark(descB, x, N)

        check_res = d_check_solution(N, N, 1, A, N, b, x, N)
    end

    return check_res, t
end
