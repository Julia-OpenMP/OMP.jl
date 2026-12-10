# KASTORS strassen: port of kastors/strassen/src/strassen.c and kastors/strassen/include/strassen.h (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)
# A C matrix pointer `REAL *X` is a vector `Xv` and the 0-based offset `X` of X[0] in it.
# The including script defines `_OPENMP` (and `strassen_main_par`).
include(joinpath(@__DIR__, "..", "common", "main.jl"))
include(joinpath(@__DIR__, "strassen-seq.jl"))

const SizeAtWhichNaiveAlgorithmIsMoreEfficient = 16
const EPSILON = 1.0e-6
const NumberOfVariables = 11
const RAND_MAX = 2147483647  # glibc

# libc `rand` as at C program start (Julia's runtime seeds it): call once, before the first run.
srand_startup() = ccall(:srand, Cvoid, (Cuint,), 1)

# The 11 quadrants of an OptimizedStrassenMultiply call, malloc'd and freed as in C.
heap_alloc(n::Int) = unsafe_wrap(Vector{Float64}, Ptr{Float64}(Libc.malloc(n * sizeof(Float64))), n)
heap_free(heap::Vector{Float64}) = Libc.free(pointer(heap))

function FastNaiveMatrixMultiply(Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int, Bv::Vector{Float64},
                                 B::Int, MatrixSize::Int, RowWidthC::Int, RowWidthA::Int, RowWidthB::Int)
    RowIncrementC = RowWidthC - MatrixSize
    ARowStart = A
    @inbounds for Vertical in 0:MatrixSize-1
        for Horizontal in 0:8:MatrixSize-1
            BColumnStart = B + Horizontal
            FirstARowValue = Av[ARowStart+1]
            ARowStart += 1

            Sum0 = FirstARowValue * Bv[BColumnStart+1]
            Sum1 = FirstARowValue * Bv[BColumnStart+2]
            Sum2 = FirstARowValue * Bv[BColumnStart+3]
            Sum3 = FirstARowValue * Bv[BColumnStart+4]
            Sum4 = FirstARowValue * Bv[BColumnStart+5]
            Sum5 = FirstARowValue * Bv[BColumnStart+6]
            Sum6 = FirstARowValue * Bv[BColumnStart+7]
            Sum7 = FirstARowValue * Bv[BColumnStart+8]

            for Products in 1:MatrixSize-1
                ARowValue = Av[ARowStart+1]
                ARowStart += 1
                BColumnStart += RowWidthB
                Sum0 += ARowValue * Bv[BColumnStart+1]
                Sum1 += ARowValue * Bv[BColumnStart+2]
                Sum2 += ARowValue * Bv[BColumnStart+3]
                Sum3 += ARowValue * Bv[BColumnStart+4]
                Sum4 += ARowValue * Bv[BColumnStart+5]
                Sum5 += ARowValue * Bv[BColumnStart+6]
                Sum6 += ARowValue * Bv[BColumnStart+7]
                Sum7 += ARowValue * Bv[BColumnStart+8]
            end
            ARowStart -= MatrixSize

            Cv[C+1] = Sum0
            Cv[C+2] = Sum1
            Cv[C+3] = Sum2
            Cv[C+4] = Sum3
            Cv[C+5] = Sum4
            Cv[C+6] = Sum5
            Cv[C+7] = Sum6
            Cv[C+8] = Sum7
            C += 8
        end
        ARowStart += RowWidthA
        C += RowIncrementC
    end
end

function FastAdditiveNaiveMatrixMultiply(Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int,
                                         Bv::Vector{Float64}, B::Int, MatrixSize::Int, RowWidthC::Int,
                                         RowWidthA::Int, RowWidthB::Int)
    RowIncrementC = RowWidthC - MatrixSize
    ARowStart = A
    @inbounds for Vertical in 0:MatrixSize-1
        for Horizontal in 0:8:MatrixSize-1
            BColumnStart = B + Horizontal

            Sum0 = Cv[C+1]
            Sum1 = Cv[C+2]
            Sum2 = Cv[C+3]
            Sum3 = Cv[C+4]
            Sum4 = Cv[C+5]
            Sum5 = Cv[C+6]
            Sum6 = Cv[C+7]
            Sum7 = Cv[C+8]

            for Products in 0:MatrixSize-1
                ARowValue = Av[ARowStart+1]
                ARowStart += 1

                Sum0 += ARowValue * Bv[BColumnStart+1]
                Sum1 += ARowValue * Bv[BColumnStart+2]
                Sum2 += ARowValue * Bv[BColumnStart+3]
                Sum3 += ARowValue * Bv[BColumnStart+4]
                Sum4 += ARowValue * Bv[BColumnStart+5]
                Sum5 += ARowValue * Bv[BColumnStart+6]
                Sum6 += ARowValue * Bv[BColumnStart+7]
                Sum7 += ARowValue * Bv[BColumnStart+8]

                BColumnStart += RowWidthB
            end
            ARowStart -= MatrixSize

            Cv[C+1] = Sum0
            Cv[C+2] = Sum1
            Cv[C+3] = Sum2
            Cv[C+4] = Sum3
            Cv[C+5] = Sum4
            Cv[C+6] = Sum5
            Cv[C+7] = Sum6
            Cv[C+8] = Sum7
            C += 8
        end
        ARowStart += RowWidthA
        C += RowIncrementC
    end
end

function MultiplyByDivideAndConquer(Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int, Bv::Vector{Float64},
                                    B::Int, MatrixSize::Int, RowWidthC::Int, RowWidthA::Int, RowWidthB::Int,
                                    AdditiveMode::Int)
    QuadrantSize = MatrixSize >> 1

    A01 = A + QuadrantSize
    A10 = A + RowWidthA * QuadrantSize
    A11 = A10 + QuadrantSize

    B01 = B + QuadrantSize
    B10 = B + RowWidthB * QuadrantSize
    B11 = B10 + QuadrantSize

    C01 = C + QuadrantSize
    C10 = C + RowWidthC * QuadrantSize
    C11 = C10 + QuadrantSize

    if QuadrantSize > SizeAtWhichNaiveAlgorithmIsMoreEfficient
        MultiplyByDivideAndConquer(Cv, C, Av, A, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, AdditiveMode)
        MultiplyByDivideAndConquer(Cv, C01, Av, A, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB,
                                   AdditiveMode)
        MultiplyByDivideAndConquer(Cv, C11, Av, A10, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB,
                                   AdditiveMode)
        MultiplyByDivideAndConquer(Cv, C10, Av, A10, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB,
                                   AdditiveMode)
        MultiplyByDivideAndConquer(Cv, C, Av, A01, Bv, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, 1)
        MultiplyByDivideAndConquer(Cv, C01, Av, A01, Bv, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, 1)
        MultiplyByDivideAndConquer(Cv, C11, Av, A11, Bv, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, 1)
        MultiplyByDivideAndConquer(Cv, C10, Av, A11, Bv, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, 1)
    else
        if AdditiveMode != 0
            FastAdditiveNaiveMatrixMultiply(Cv, C, Av, A, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(Cv, C01, Av, A, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(Cv, C11, Av, A10, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(Cv, C10, Av, A10, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        else
            FastNaiveMatrixMultiply(Cv, C, Av, A, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(Cv, C01, Av, A, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(Cv, C11, Av, A10, Bv, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(Cv, C10, Av, A10, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        end
        FastAdditiveNaiveMatrixMultiply(Cv, C, Av, A01, Bv, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(Cv, C01, Av, A01, Bv, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(Cv, C11, Av, A11, Bv, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(Cv, C10, Av, A11, Bv, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
    end
    return
end

# One task of `init_matrix`.
function init_block(A::Vector{Float64}, an::Int, i::Int, j::Int, bs::Int)
    seed = Ref{Cuint}(ccall(:rand, Cint, ()))
    @inbounds for ii in i:i+bs-1, jj in 0:j+bs-1  # sic: jj from 0
        A[ii*an+jj+1] = Float64(ccall(:rand_r, Cint, (Ref{Cuint},), seed)) / RAND_MAX
    end
end

function init_matrix(n::Int, A::Vector{Float64}, an::Int, bs::Int)
    @static if _OPENMP
        @pragma "omp parallel" begin
            @pragma "omp masked" begin
                for i in 0:bs:n-1, j in 0:bs:n-1
                    @pragma "omp task firstprivate(i, j, bs, an)" begin
                        init_block(A, an, i, j, bs)
                    end
                end
            end
        end
    else
        for i in 0:bs:n-1, j in 0:bs:n-1
            init_block(A, an, i, j, bs)
        end
    end
end

function compare_matrix(n::Int, A::Vector{Float64}, an::Int, B::Vector{Float64}, bn::Int)::Int
    for i in 0:n-1, j in 0:n-1
        c = A[i*an+j+1] - B[i*bn+j+1]
        if c < 0.0
            c = -c
        end
        c = c / A[i*an+j+1]
        c > EPSILON && return 0
    end
    return 1
end

function matrix_multiply(A::Vector{Float64}, B::Vector{Float64}, C::Vector{Float64}, matrix_size::Int)
    @inbounds for i in 0:matrix_size-1, j in 0:matrix_size-1
        res = 0.0
        for k in 0:matrix_size-1
            res += A[i*matrix_size+k+1] * B[k*matrix_size+j+1]
        end
        C[i*matrix_size+j+1] = res
    end
end

function run(params::UserParameters)::Float64
    matrix_size = params.matrix_size
    cutoff_size = params.cutoff_size
    cutoff_depth = params.cutoff_depth
    if matrix_size <= 0
        matrix_size = 256
        params.matrix_size = matrix_size
    end
    if cutoff_size <= 0
        cutoff_size = 64
        params.cutoff_size = cutoff_size
    end
    if cutoff_depth <= 0
        cutoff_depth = 4
        params.cutoff_depth = cutoff_depth
    end

    A = Vector{Float64}(undef, matrix_size * matrix_size)
    B = Vector{Float64}(undef, matrix_size * matrix_size)
    C = Vector{Float64}(undef, matrix_size * matrix_size)

    init_matrix(matrix_size, A, matrix_size, matrix_size ÷ 8)
    init_matrix(matrix_size, B, matrix_size, matrix_size ÷ 8)

    # C passes (C, A, B) to strassen_main_*(A, B, C, ...), computing B = (uninitialized C) x A: fixed
    start = time_ns()
    @static if _OPENMP
        strassen_main_par(A, B, C, matrix_size, cutoff_size, cutoff_depth)
    else
        strassen_main_seq(A, B, C, matrix_size, cutoff_size)
    end
    wtime = (time_ns() - start) / 1e9

    if params.check
        D = Vector{Float64}(undef, matrix_size * matrix_size)
        matrix_multiply(A, B, D, matrix_size)
        params.succeed = compare_matrix(matrix_size, C, matrix_size, D, matrix_size)
    end
    return wtime
end
