# KASTORS plasma: port of kastors/plasma/include/*.h, src/{auxiliary,dauxiliary,descriptor,global,workspace}.c (BSD-3-Clause)
# A C pointer into an array is a view from its offset to the end of the array (`ptr`).
include(joinpath(@__DIR__, "..", "common", "main.jl"))
using LinearAlgebra
using LinearAlgebra: BlasInt
using LinearAlgebra.BLAS: @blasfunc

const PLASMA_SUCCESS = 0
const PLASMA_ERR_NOT_SUPPORTED = -103

const PlasmaNoTrans = 111
const PlasmaTrans = 112
const PlasmaConjTrans = 113
const PlasmaUpper = 121
const PlasmaLower = 122
const PlasmaUpperLower = 123
const PlasmaNonUnit = 131
const PlasmaUnit = 132
const PlasmaLeft = 141
const PlasmaRight = 142
const PlasmaForward = 391
const PlasmaBackward = 392
const PlasmaColumnwise = 401
const PlasmaRowwise = 402
const PlasmaW = 501
const PlasmaA2 = 502

const CblasNoTrans = 111
const CblasTrans = 112
const CblasUpper = 121
const CblasLower = 122
const CblasNonUnit = 131
const CblasUnit = 132
const CblasLeft = 141
const CblasRight = 142

const plasma_lapack_constants = let c = fill("", 411)
    for (k, s) in (101 => "Row", 102 => "Column", 103 => "CCRB", 104 => "CRRB", 105 => "RCRB", 106 => "RRRB",
                   111 => "No transpose", 112 => "Transpose", 113 => "Conjugate transpose",
                   121 => "Upper", 122 => "Lower", 123 => "All", 131 => "Non-unit", 132 => "Unit",
                   141 => "Left", 142 => "Right", 157 => "Epsilon", 171 => "One norm", 174 => "Frobenius norm",
                   175 => "Infinity norm", 177 => "Maximum norm", 201 => "Uniform", 202 => "Symmetric",
                   203 => "Normal", 241 => "Hermitian", 242 => "Positive ev Hermitian", 243 => "NonSymmetric pos sv",
                   244 => "Symmetric pos sv", 291 => "No Packing", 292 => "U zero out subdiag",
                   293 => "L zero out superdiag", 294 => "C", 295 => "R", 296 => "B", 297 => "Q", 298 => "Z",
                   301 => "No vectors", 302 => "Vectors needed", 303 => "I", 304 => "A", 391 => "Forward",
                   392 => "Backward", 401 => "Columnwise", 402 => "Rowwise")
        c[k+1] = s
    end
    c
end
lapack_const(plasma_const) = plasma_lapack_constants[plasma_const+1][1]

coreblas_error(func, k, str, ret = nothing) = (println(stderr, "$func: Parameter $k / $str"); ret)

"C `&p[k]` (`p + k`) for a pointer `p` into an array."
ptr(p::AbstractVector, k::Integer) = view(p, k+1:lastindex(p))

# Tile matrix descriptor: tiles stored contiguously in the order A11, A21, A12, A22 (plasma.h)
struct PLASMA_desc
    mat::Vector{Float64}
    A21::Int
    A12::Int
    A22::Int
    mb::Int
    nb::Int
    bsiz::Int
    lm::Int
    ln::Int
    lm1::Int
    ln1::Int
    lmt::Int
    lnt::Int
    i::Int
    j::Int
    m::Int
    n::Int
    mt::Int
    nt::Int
end

function plasma_desc_init(mat::Vector{Float64}, mb, nb, bsiz, lm, ln, i, j, m, n)
    A21 = (lm - lm % mb) * (ln - ln % nb)
    A12 = (lm % mb) * (ln - ln % nb)
    A22 = (lm - lm % mb) * (ln % nb)
    return PLASMA_desc(mat, A21, A12 + A21, A22 + A12 + A21, mb, nb, bsiz, lm, ln, lm ÷ mb, ln ÷ nb,
                       lm % mb == 0 ? lm ÷ mb : lm ÷ mb + 1, ln % nb == 0 ? ln ÷ nb : ln ÷ nb + 1, i, j, m, n,
                       m == 0 ? 0 : (i + m - 1) ÷ mb - i ÷ mb + 1, n == 0 ? 0 : (j + n - 1) ÷ nb - j ÷ nb + 1)
end

function plasma_desc_submatrix(descA::PLASMA_desc, i, j, m, n)
    if (descA.i + i + m) > descA.lm
        coreblas_error("plasma_desc_submatrix", 2, "plasma_desc_submatrix: The number of rows (i+m) of the submatrix doesn't fit in the parent matrix")
    end
    if (descA.j + j + n) > descA.ln
        coreblas_error("plasma_desc_submatrix", 3, "plasma_desc_submatrix: The number of rows (j+n) of the submatrix doesn't fit in the parent matrix")
    end
    mb = descA.mb
    nb = descA.nb
    bi = descA.i + i
    bj = descA.j + j
    return PLASMA_desc(descA.mat, descA.A21, descA.A12, descA.A22, mb, nb, descA.bsiz, descA.lm, descA.ln,
                       descA.lm1, descA.ln1, descA.lmt, descA.lnt, bi, bj, m, n,
                       m == 0 ? 0 : (bi + m - 1) ÷ mb - bi ÷ mb + 1, n == 0 ? 0 : (bj + n - 1) ÷ nb - bj ÷ nb + 1)
end

PLASMA_Desc_Create(mat::Vector{Float64}, mb, nb, bsiz, lm, ln, i, j, m, n) =
    plasma_desc_init(mat, mb, nb, bsiz, lm, ln, i, j, m, n)

"Address of tile (m, n) (descriptor.h plasma_getaddr)."
function BLKADDR(A::PLASMA_desc, m, n)
    mm = m + A.i ÷ A.mb
    nn = n + A.j ÷ A.nb
    offset = if mm < A.lm1
        nn < A.ln1 ? A.bsiz * (mm + A.lm1 * nn) : A.A12 + A.mb * (A.ln % A.nb) * mm
    else
        nn < A.ln1 ? A.A21 + A.nb * (A.lm % A.mb) * nn : A.A22
    end
    return ptr(A.mat, offset)
end

BLKLDD(A::PLASMA_desc, k) = (k + A.i ÷ A.mb) < A.lm1 ? A.mb : A.lm % A.mb

"posix_memalign(getpagesize()) of the drivers; the GC frees it."
function plasma_memalign(n::Integer)
    p = Ref{Ptr{Cvoid}}(C_NULL)
    if ccall(:posix_memalign, Cint, (Ref{Ptr{Cvoid}}, Csize_t, Csize_t), p, ccall(:getpagesize, Cint, ()),
             n * sizeof(Float64)) != 0
        error("Error allocating memory...")
    end
    return unsafe_wrap(Array, Ptr{Float64}(p[]), n; own = true)
end

function plasma_alloc_ibnb_tile(M, N, IB, NB)
    MT = M % NB == 0 ? M ÷ NB : M ÷ NB + 1
    NT = N % NB == 0 ? N ÷ NB : N ÷ NB + 1
    return plasma_desc_init(Vector{Float64}(undef, MT * IB * NT * NB), IB, NB, IB * NB, MT * IB, NT * NB, 0, 0, MT * IB, NT * NB)
end

# cblas.h / lapacke.h (column-major) -> the Fortran BLAS/LAPACK routines they call; cblas_idamax is 0-based
const libblastrampoline = LinearAlgebra.BLAS.libblastrampoline

cblas_dgemm(transA, transB, M, N, K, alpha, A, lda, B, ldb, beta, C, ldc) =
    ccall((@blasfunc(dgemm_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt},
           Ptr{Float64}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Clong, Clong),
          lapack_const(transA), lapack_const(transB), M, N, K, alpha, A, lda, B, ldb, beta, C, ldc, 1, 1)

cblas_dtrsm(side, uplo, transA, diag, M, N, alpha, A, lda, B, ldb) =
    ccall((@blasfunc(dtrsm_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64},
           Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Clong, Clong, Clong, Clong),
          lapack_const(side), lapack_const(uplo), lapack_const(transA), lapack_const(diag), M, N, alpha, A, lda, B, ldb, 1, 1, 1, 1)

cblas_dtrmm(side, uplo, transA, diag, M, N, alpha, A, lda, B, ldb) =
    ccall((@blasfunc(dtrmm_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64},
           Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Clong, Clong, Clong, Clong),
          lapack_const(side), lapack_const(uplo), lapack_const(transA), lapack_const(diag), M, N, alpha, A, lda, B, ldb, 1, 1, 1, 1)

cblas_dsyrk(uplo, trans, N, K, alpha, A, lda, beta, C, ldc) =
    ccall((@blasfunc(dsyrk_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt},
           Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Clong, Clong),
          lapack_const(uplo), lapack_const(trans), N, K, alpha, A, lda, beta, C, ldc, 1, 1)

cblas_dgemv(trans, M, N, alpha, A, lda, X, incX, beta, Y, incY) =
    ccall((@blasfunc(dgemv_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64},
           Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Clong),
          lapack_const(trans), M, N, alpha, A, lda, X, incX, beta, Y, incY, 1)

cblas_dtrmv(uplo, trans, diag, N, A, lda, X, incX) =
    ccall((@blasfunc(dtrmv_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt},
           Clong, Clong, Clong),
          lapack_const(uplo), lapack_const(trans), lapack_const(diag), N, A, lda, X, incX, 1, 1, 1)

cblas_dger(M, N, alpha, X, incX, Y, incY, A, lda) =
    ccall((@blasfunc(dger_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt},
           Ptr{Float64}, Ref{BlasInt}),
          M, N, alpha, X, incX, Y, incY, A, lda)

cblas_daxpy(N, alpha, X, incX, Y, incY) =
    ccall((@blasfunc(daxpy_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}), N, alpha, X, incX, Y, incY)

cblas_dcopy(N, X, incX, Y, incY) =
    ccall((@blasfunc(dcopy_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}), N, X, incX, Y, incY)

cblas_dscal(N, alpha, X, incX) =
    ccall((@blasfunc(dscal_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ref{Float64}, Ptr{Float64}, Ref{BlasInt}), N, alpha, X, incX)

cblas_dswap(N, X, incX, Y, incY) =
    ccall((@blasfunc(dswap_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}), N, X, incX, Y, incY)

cblas_idamax(N, X, incX) =
    max(Int(ccall((@blasfunc(idamax_), libblastrampoline), BlasInt,
                  (Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}), N, X, incX)) - 1, 0)

function LAPACKE_dpotrf_work(uplo, n, a, lda)
    info = Ref{BlasInt}(0)
    ccall((@blasfunc(dpotrf_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ref{BlasInt}, Clong), uplo, n, a, lda, info, 1)
    return Int(info[])
end

LAPACKE_dlacpy_work(uplo, m, n, a, lda, b, ldb) =
    ccall((@blasfunc(dlacpy_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Clong),
          uplo, m, n, a, lda, b, ldb, 1)

LAPACKE_dlange_work(norm, m, n, a, lda, work) =
    ccall((@blasfunc(dlange_), libblastrampoline), Float64,
          (Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Clong),
          norm, m, n, a, lda, work, 1)

function LAPACKE_dgeqr2_work(m, n, a, lda, tau, work)
    info = Ref{BlasInt}(0)
    ccall((@blasfunc(dgeqr2_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ptr{Float64}, Ref{BlasInt}),
          m, n, a, lda, tau, work, info)
    return Int(info[])
end

LAPACKE_dlarft_work(direct, storev, n, k, v, ldv, tau, t, ldt) =
    ccall((@blasfunc(dlarft_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64},
           Ptr{Float64}, Ref{BlasInt}, Clong, Clong),
          direct, storev, n, k, v, ldv, tau, t, ldt, 1, 1)

LAPACKE_dlarfb_work(side, trans, direct, storev, m, n, k, v, ldv, t, ldt, c, ldc, work, ldwork) =
    ccall((@blasfunc(dlarfb_), libblastrampoline), Cvoid,
          (Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{UInt8}, Ref{BlasInt}, Ref{BlasInt}, Ref{BlasInt}, Ptr{Float64},
           Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}, Ref{BlasInt},
           Clong, Clong, Clong, Clong),
          side, trans, direct, storev, m, n, k, v, ldv, t, ldt, c, ldc, work, ldwork, 1, 1, 1, 1)

LAPACKE_dlarfg_work(n, alpha, x, incx, tau) =
    ccall((@blasfunc(dlarfg_), libblastrampoline), Cvoid,
          (Ref{BlasInt}, Ptr{Float64}, Ptr{Float64}, Ref{BlasInt}, Ptr{Float64}), n, alpha, x, incx, tau)

LAPACKE_dlamch_work(cmach) =
    ccall((@blasfunc(dlamch_), libblastrampoline), Float64, (Ref{UInt8}, Clong), cmach, 1)

function d_check_solution(M, N, NRHS, A, LDA, B, X, LDB)
    zone = 1.0
    mzone = -1.0
    work = Vector{Float64}(undef, max(M, N))

    LAPACKE_dlange_work('i', M, N, A, LDA, work)
    LAPACKE_dlange_work('i', M, NRHS, X, LDB, work)
    LAPACKE_dlange_work('i', N, NRHS, B, LDB, work)

    cblas_dgemm(CblasNoTrans, CblasNoTrans, M, NRHS, N, zone, A, LDA, X, LDB, mzone, B, LDB)

    return LAPACKE_dlange_work('i', N, NRHS, B, LDB, work)
end

include(joinpath(@__DIR__, "core_blas.jl"))
include(joinpath(@__DIR__, "compute.jl"))
