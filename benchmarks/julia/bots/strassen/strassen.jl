# BOTS strassen: port of bots/omp-tasks/strassen/{strassen.c,strassen.h,app-desc.h} (GPL-2.0-or-later)
# strassen.c also carries the "Copyright (c) 1996 Massachusetts Institute of Technology" permission notice.
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :final && error("strassen has no final cut-off version: set BOTS_CUTOFF to none, manual or if")

const REAL = Float64
const SizeAtWhichNaiveAlgorithmIsMoreEfficient = 16
const EPSILON = 1.0e-6
const NumberOfVariables = 11
const RAND_MAX = 2147483647  # glibc

# C pointer arithmetic `p + k` (Julia's `Ptr + Int` counts bytes)
@inline elem(p::Ptr{REAL}, k::Int) = p + k * sizeof(REAL)

@inline quadrants(X::Ptr{REAL}, RowWidth::Int, QuadrantSize::Int) =
    (X, elem(X, QuadrantSize), elem(X, RowWidth * QuadrantSize), elem(X, RowWidth * QuadrantSize + QuadrantSize))

function FastNaiveMatrixMultiply(C::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL}, MatrixSize::Int,
                                 RowWidthC::Int, RowWidthA::Int, RowWidthB::Int)
    RowWidthBInBytes = RowWidthB << 3
    RowWidthAInBytes = RowWidthA << 3
    MatrixWidthInBytes = MatrixSize << 3
    RowIncrementC = (RowWidthC - MatrixSize) << 3
    ARowStart = A
    for Vertical in 0:MatrixSize-1
        for Horizontal in 0:8:MatrixSize-1
            BColumnStart = elem(B, Horizontal)
            FirstARowValue = unsafe_load(ARowStart)
            ARowStart = elem(ARowStart, 1)
            Sum0 = FirstARowValue * unsafe_load(BColumnStart, 1)
            Sum1 = FirstARowValue * unsafe_load(BColumnStart, 2)
            Sum2 = FirstARowValue * unsafe_load(BColumnStart, 3)
            Sum3 = FirstARowValue * unsafe_load(BColumnStart, 4)
            Sum4 = FirstARowValue * unsafe_load(BColumnStart, 5)
            Sum5 = FirstARowValue * unsafe_load(BColumnStart, 6)
            Sum6 = FirstARowValue * unsafe_load(BColumnStart, 7)
            Sum7 = FirstARowValue * unsafe_load(BColumnStart, 8)
            for Products in 1:MatrixSize-1
                ARowValue = unsafe_load(ARowStart)
                ARowStart = elem(ARowStart, 1)
                BColumnStart += RowWidthBInBytes
                Sum0 += ARowValue * unsafe_load(BColumnStart, 1)
                Sum1 += ARowValue * unsafe_load(BColumnStart, 2)
                Sum2 += ARowValue * unsafe_load(BColumnStart, 3)
                Sum3 += ARowValue * unsafe_load(BColumnStart, 4)
                Sum4 += ARowValue * unsafe_load(BColumnStart, 5)
                Sum5 += ARowValue * unsafe_load(BColumnStart, 6)
                Sum6 += ARowValue * unsafe_load(BColumnStart, 7)
                Sum7 += ARowValue * unsafe_load(BColumnStart, 8)
            end
            ARowStart -= MatrixWidthInBytes
            unsafe_store!(C, Sum0, 1)
            unsafe_store!(C, Sum1, 2)
            unsafe_store!(C, Sum2, 3)
            unsafe_store!(C, Sum3, 4)
            unsafe_store!(C, Sum4, 5)
            unsafe_store!(C, Sum5, 6)
            unsafe_store!(C, Sum6, 7)
            unsafe_store!(C, Sum7, 8)
            C = elem(C, 8)
        end
        ARowStart += RowWidthAInBytes
        C += RowIncrementC
    end
end

function FastAdditiveNaiveMatrixMultiply(C::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL}, MatrixSize::Int,
                                         RowWidthC::Int, RowWidthA::Int, RowWidthB::Int)
    RowWidthBInBytes = RowWidthB << 3
    RowWidthAInBytes = RowWidthA << 3
    MatrixWidthInBytes = MatrixSize << 3
    RowIncrementC = (RowWidthC - MatrixSize) << 3
    ARowStart = A
    for Vertical in 0:MatrixSize-1
        for Horizontal in 0:8:MatrixSize-1
            BColumnStart = elem(B, Horizontal)
            Sum0 = unsafe_load(C, 1)
            Sum1 = unsafe_load(C, 2)
            Sum2 = unsafe_load(C, 3)
            Sum3 = unsafe_load(C, 4)
            Sum4 = unsafe_load(C, 5)
            Sum5 = unsafe_load(C, 6)
            Sum6 = unsafe_load(C, 7)
            Sum7 = unsafe_load(C, 8)
            for Products in 0:MatrixSize-1
                ARowValue = unsafe_load(ARowStart)
                ARowStart = elem(ARowStart, 1)
                Sum0 += ARowValue * unsafe_load(BColumnStart, 1)
                Sum1 += ARowValue * unsafe_load(BColumnStart, 2)
                Sum2 += ARowValue * unsafe_load(BColumnStart, 3)
                Sum3 += ARowValue * unsafe_load(BColumnStart, 4)
                Sum4 += ARowValue * unsafe_load(BColumnStart, 5)
                Sum5 += ARowValue * unsafe_load(BColumnStart, 6)
                Sum6 += ARowValue * unsafe_load(BColumnStart, 7)
                Sum7 += ARowValue * unsafe_load(BColumnStart, 8)
                BColumnStart += RowWidthBInBytes
            end
            ARowStart -= MatrixWidthInBytes
            unsafe_store!(C, Sum0, 1)
            unsafe_store!(C, Sum1, 2)
            unsafe_store!(C, Sum2, 3)
            unsafe_store!(C, Sum3, 4)
            unsafe_store!(C, Sum4, 5)
            unsafe_store!(C, Sum5, 6)
            unsafe_store!(C, Sum6, 7)
            unsafe_store!(C, Sum7, 8)
            C = elem(C, 8)
        end
        ARowStart += RowWidthAInBytes
        C += RowIncrementC
    end
end

function MultiplyByDivideAndConquer(C::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL}, MatrixSize::Int,
                                    RowWidthC::Int, RowWidthA::Int, RowWidthB::Int, AdditiveMode::Bool)
    QuadrantSize = MatrixSize >> 1
    A00, A01, A10, A11 = quadrants(A, RowWidthA, QuadrantSize)
    B00, B01, B10, B11 = quadrants(B, RowWidthB, QuadrantSize)
    C00, C01, C10, C11 = quadrants(C, RowWidthC, QuadrantSize)
    if QuadrantSize > SizeAtWhichNaiveAlgorithmIsMoreEfficient
        MultiplyByDivideAndConquer(C00, A00, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, AdditiveMode)
        MultiplyByDivideAndConquer(C01, A00, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, AdditiveMode)
        MultiplyByDivideAndConquer(C11, A10, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, AdditiveMode)
        MultiplyByDivideAndConquer(C10, A10, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, AdditiveMode)
        MultiplyByDivideAndConquer(C00, A01, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, true)
        MultiplyByDivideAndConquer(C01, A01, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, true)
        MultiplyByDivideAndConquer(C11, A11, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, true)
        MultiplyByDivideAndConquer(C10, A11, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, true)
    else
        if AdditiveMode
            FastAdditiveNaiveMatrixMultiply(C00, A00, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(C01, A00, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(C11, A10, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastAdditiveNaiveMatrixMultiply(C10, A10, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        else
            FastNaiveMatrixMultiply(C00, A00, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(C01, A00, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(C11, A10, B01, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
            FastNaiveMatrixMultiply(C10, A10, B00, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        end
        FastAdditiveNaiveMatrixMultiply(C00, A01, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(C01, A01, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(C11, A11, B11, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
        FastAdditiveNaiveMatrixMultiply(C10, A11, B10, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
    end
end

# The code OptimizedStrassenMultiply_{seq,par} share: heap of S1..S8, M2, M5, T1sMULT (malloc'd,
# 32-byte aligned), the sums S1..S8 before the 7 products, and the combination of the products in C.
function strassen_heap(QuadrantSize::Int)
    QuadrantSizeInBytes = sizeof(REAL) * QuadrantSize * QuadrantSize + 32
    StartHeap = Libc.malloc(QuadrantSizeInBytes * NumberOfVariables)
    Heap = UInt(StartHeap)
    Heap & 31 != 0 && (Heap += 32 - (Heap & 31))
    return StartHeap, ntuple(k -> Ptr{REAL}(Heap + (k - 1) * QuadrantSizeInBytes), Val(NumberOfVariables))
end

function strassen_sums(S1::Ptr{REAL}, S2::Ptr{REAL}, S3::Ptr{REAL}, S4::Ptr{REAL}, S5::Ptr{REAL},
                       S6::Ptr{REAL}, S7::Ptr{REAL}, S8::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL},
                       QuadrantSize::Int, RowWidthA::Int, RowWidthB::Int)
    A11, A12, A21, A22 = quadrants(A, RowWidthA, QuadrantSize)
    B11, B12, B21, B22 = quadrants(B, RowWidthB, QuadrantSize)
    RowIncrementA = (RowWidthA - QuadrantSize) << 3
    RowIncrementB = (RowWidthB - QuadrantSize) << 3
    TempMatrixOffset = MatrixOffsetA = MatrixOffsetB = 0
    for Row in 0:QuadrantSize-1
        for Column in 0:QuadrantSize-1
            # S4 = A12 - ( S2 = ( S1 = A21 + A22 ) - A11 )
            s1 = unsafe_load(A21 + MatrixOffsetA) + unsafe_load(A22 + MatrixOffsetA)
            unsafe_store!(S1 + TempMatrixOffset, s1)
            s2 = s1 - unsafe_load(A11 + MatrixOffsetA)
            unsafe_store!(S2 + TempMatrixOffset, s2)
            unsafe_store!(S4 + TempMatrixOffset, unsafe_load(A12 + MatrixOffsetA) - s2)
            # S8 = (S6 = B22 - ( S5 = B12 - B11 ) ) - B21
            s5 = unsafe_load(B12 + MatrixOffsetB) - unsafe_load(B11 + MatrixOffsetB)
            unsafe_store!(S5 + TempMatrixOffset, s5)
            s6 = unsafe_load(B22 + MatrixOffsetB) - s5
            unsafe_store!(S6 + TempMatrixOffset, s6)
            unsafe_store!(S8 + TempMatrixOffset, s6 - unsafe_load(B21 + MatrixOffsetB))
            # S3 = A11 - A21
            unsafe_store!(S3 + TempMatrixOffset, unsafe_load(A11 + MatrixOffsetA) - unsafe_load(A21 + MatrixOffsetA))
            # S7 = B22 - B12
            unsafe_store!(S7 + TempMatrixOffset, unsafe_load(B22 + MatrixOffsetB) - unsafe_load(B12 + MatrixOffsetB))
            TempMatrixOffset += sizeof(REAL)
            MatrixOffsetA += sizeof(REAL)
            MatrixOffsetB += sizeof(REAL)
        end
        MatrixOffsetA += RowIncrementA
        MatrixOffsetB += RowIncrementB
    end
end

function strassen_combine(C::Ptr{REAL}, M2::Ptr{REAL}, M5::Ptr{REAL}, T1sMULT::Ptr{REAL},
                          QuadrantSize::Int, RowWidthC::Int)
    C11, C12, C21, C22 = quadrants(C, RowWidthC, QuadrantSize)
    RowIncrementC = (RowWidthC - QuadrantSize) << 3
    for Row in 0:QuadrantSize-1
        for Column in 0:4:QuadrantSize-1
            LocalM5_0 = unsafe_load(M5, 1)
            LocalM5_1 = unsafe_load(M5, 2)
            LocalM5_2 = unsafe_load(M5, 3)
            LocalM5_3 = unsafe_load(M5, 4)
            LocalM2_0 = unsafe_load(M2, 1)
            LocalM2_1 = unsafe_load(M2, 2)
            LocalM2_2 = unsafe_load(M2, 3)
            LocalM2_3 = unsafe_load(M2, 4)
            T1_0 = unsafe_load(T1sMULT, 1) + LocalM2_0
            T1_1 = unsafe_load(T1sMULT, 2) + LocalM2_1
            T1_2 = unsafe_load(T1sMULT, 3) + LocalM2_2
            T1_3 = unsafe_load(T1sMULT, 4) + LocalM2_3
            T2_0 = unsafe_load(C22, 1) + T1_0
            T2_1 = unsafe_load(C22, 2) + T1_1
            T2_2 = unsafe_load(C22, 3) + T1_2
            T2_3 = unsafe_load(C22, 4) + T1_3
            unsafe_store!(C11, unsafe_load(C11, 1) + LocalM2_0, 1)
            unsafe_store!(C11, unsafe_load(C11, 2) + LocalM2_1, 2)
            unsafe_store!(C11, unsafe_load(C11, 3) + LocalM2_2, 3)
            unsafe_store!(C11, unsafe_load(C11, 4) + LocalM2_3, 4)
            unsafe_store!(C12, unsafe_load(C12, 1) + (LocalM5_0 + T1_0), 1)
            unsafe_store!(C12, unsafe_load(C12, 2) + (LocalM5_1 + T1_1), 2)
            unsafe_store!(C12, unsafe_load(C12, 3) + (LocalM5_2 + T1_2), 3)
            unsafe_store!(C12, unsafe_load(C12, 4) + (LocalM5_3 + T1_3), 4)
            unsafe_store!(C22, LocalM5_0 + T2_0, 1)
            unsafe_store!(C22, LocalM5_1 + T2_1, 2)
            unsafe_store!(C22, LocalM5_2 + T2_2, 3)
            unsafe_store!(C22, LocalM5_3 + T2_3, 4)
            unsafe_store!(C21, -unsafe_load(C21, 1) + T2_0, 1)
            unsafe_store!(C21, -unsafe_load(C21, 2) + T2_1, 2)
            unsafe_store!(C21, -unsafe_load(C21, 3) + T2_2, 3)
            unsafe_store!(C21, -unsafe_load(C21, 4) + T2_3, 4)
            M5 = elem(M5, 4)
            M2 = elem(M2, 4)
            T1sMULT = elem(T1sMULT, 4)
            C11 = elem(C11, 4)
            C12 = elem(C12, 4)
            C21 = elem(C21, 4)
            C22 = elem(C22, 4)
        end
        C11 += RowIncrementC
        C12 += RowIncrementC
        C21 += RowIncrementC
        C22 += RowIncrementC
    end
end

function OptimizedStrassenMultiply_seq(C::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL}, MatrixSize::Int,
                                       RowWidthC::Int, RowWidthA::Int, RowWidthB::Int, Depth::Int)
    QuadrantSize = MatrixSize >> 1
    if MatrixSize <= bots_app_cutoff_value
        MultiplyByDivideAndConquer(C, A, B, MatrixSize, RowWidthC, RowWidthA, RowWidthB, false)
        return
    end
    A11, A12, A21, A22 = quadrants(A, RowWidthA, QuadrantSize)
    B11, B12, B21, B22 = quadrants(B, RowWidthB, QuadrantSize)
    C11, C12, C21, C22 = quadrants(C, RowWidthC, QuadrantSize)
    StartHeap, (S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT) = strassen_heap(QuadrantSize)
    strassen_sums(S1, S2, S3, S4, S5, S6, S7, S8, A, B, QuadrantSize, RowWidthA, RowWidthB)
    OptimizedStrassenMultiply_seq(M2, A11, B11, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB, Depth + 1)
    OptimizedStrassenMultiply_seq(M5, S1, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
    OptimizedStrassenMultiply_seq(T1sMULT, S2, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
    OptimizedStrassenMultiply_seq(C22, S3, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize, Depth + 1)
    OptimizedStrassenMultiply_seq(C11, A12, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Depth + 1)
    OptimizedStrassenMultiply_seq(C12, S4, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB, Depth + 1)
    OptimizedStrassenMultiply_seq(C21, A22, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize, Depth + 1)
    strassen_combine(C, M2, M5, T1sMULT, QuadrantSize, RowWidthC)
    Libc.free(StartHeap)
end

function OptimizedStrassenMultiply_par(C::Ptr{REAL}, A::Ptr{REAL}, B::Ptr{REAL}, MatrixSize::Int,
                                       RowWidthC::Int, RowWidthA::Int, RowWidthB::Int, Depth::Int)
    QuadrantSize = MatrixSize >> 1
    if MatrixSize <= bots_app_cutoff_value
        MultiplyByDivideAndConquer(C, A, B, MatrixSize, RowWidthC, RowWidthA, RowWidthB, false)
        return
    end
    A11, A12, A21, A22 = quadrants(A, RowWidthA, QuadrantSize)
    B11, B12, B21, B22 = quadrants(B, RowWidthB, QuadrantSize)
    C11, C12, C21, C22 = quadrants(C, RowWidthC, QuadrantSize)
    StartHeap, (S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT) = strassen_heap(QuadrantSize)
    strassen_sums(S1, S2, S3, S4, S5, S6, S7, S8, A, B, QuadrantSize, RowWidthA, RowWidthB)
    @static if BOTS_CUTOFF === :if
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(M2, A11, B11, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(M5, S1, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(T1sMULT, S2, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(C22, S3, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(C11, A12, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(C12, S4, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied if(Depth < bots_cutoff_value)" begin
            OptimizedStrassenMultiply_par(C21, A22, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize, Depth + 1)
        end
        @pragma "omp taskwait"
    elseif BOTS_CUTOFF === :manual
        if Depth < bots_cutoff_value
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(M2, A11, B11, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(M5, S1, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(T1sMULT, S2, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(C22, S3, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(C11, A12, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(C12, S4, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB, Depth + 1)
            end
            @pragma "omp task untied" begin
                OptimizedStrassenMultiply_par(C21, A22, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize, Depth + 1)
            end
            @pragma "omp taskwait"
        else
            OptimizedStrassenMultiply_par(M2, A11, B11, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB, Depth + 1)
            OptimizedStrassenMultiply_par(M5, S1, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
            OptimizedStrassenMultiply_par(T1sMULT, S2, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
            OptimizedStrassenMultiply_par(C22, S3, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize, Depth + 1)
            OptimizedStrassenMultiply_par(C11, A12, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Depth + 1)
            OptimizedStrassenMultiply_par(C12, S4, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB, Depth + 1)
            OptimizedStrassenMultiply_par(C21, A22, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize, Depth + 1)
        end
    else
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(M2, A11, B11, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(M5, S1, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(T1sMULT, S2, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(C22, S3, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(C11, A12, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(C12, S4, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB, Depth + 1)
        end
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(C21, A22, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize, Depth + 1)
        end
        @pragma "omp taskwait"
    end
    strassen_combine(C, M2, M5, T1sMULT, QuadrantSize, RowWidthC)
    Libc.free(StartHeap)
end

function init_matrix(n::Int, A::Vector{REAL}, an::Int)
    for i in 0:n-1, j in 0:n-1
        A[i*an+j+1] = Float64(ccall(:rand, Cint, ())) / Float64(RAND_MAX)
    end
end

function compare_matrix(n::Int, A::Vector{REAL}, an::Int, B::Vector{REAL}, bn::Int)
    for i in 0:n-1, j in 0:n-1
        c = A[i*an+j+1] - B[i*bn+j+1]
        c < 0.0 && (c = -c)
        c = c / A[i*an+j+1]
        if c > EPSILON
            @bots_message("Strassen: Wrong answer!\n")
            return BOTS_RESULT_UNSUCCESSFUL
        end
    end
    return BOTS_RESULT_SUCCESSFUL
end

function strassen_main_par(A::Vector{REAL}, B::Vector{REAL}, C::Vector{REAL}, n::Int)
    @bots_message("Computing parallel Strassen algorithm (n=%d) ", n)
    GC.@preserve A B C begin
        pA, pB, pC = pointer(A), pointer(B), pointer(C)
        @pragma "omp parallel" begin
            @pragma "omp single" begin
                @pragma "omp task untied" begin
                    OptimizedStrassenMultiply_par(pC, pA, pB, n, n, n, n, 1)
                end
            end
        end
    end
    @bots_message(" completed!\n")
end

function strassen_main_seq(A::Vector{REAL}, B::Vector{REAL}, C::Vector{REAL}, n::Int)
    @bots_message("Computing sequential Strassen algorithm (n=%d) ", n)
    GC.@preserve A B C OptimizedStrassenMultiply_seq(pointer(C), pointer(A), pointer(B), n, n, n, n, 1)
    @bots_message(" completed!\n")
end

global A::Vector{REAL} = REAL[]
global B::Vector{REAL} = REAL[]
global C::Vector{REAL} = REAL[]
global D::Vector{REAL} = REAL[]

function strassen_init()
    n = bots_arg_size
    if (n & (n - 1)) != 0 || n % 16 != 0
        @bots_message("Error: matrix size (%d) must be a power of 2 and a multiple of %d\n", n, 16)
        exit(1)
    end
    global A = Vector{REAL}(undef, n * n)
    global B = Vector{REAL}(undef, n * n)
    # C and D stay as C's malloc leaves them for such sizes: fresh, zeroed pages
    global C = zeros(REAL, n * n)
    global D = zeros(REAL, n * n)
    ccall(:srand, Cvoid, (Cuint,), 1)  # libc's initial seed: Julia's runtime reseeds libc rand
    init_matrix(n, A, n)
    init_matrix(n, B, n)
end

# As in app-desc.h, the kernels get (C, A, B) as their (A, B, C): they compute B = C x A and
# B = D x A, and the check compares the never-written C and D.
main(args) = bots_main(args; name = "Strassen",
    parameters = () -> @sprintf("N=%d:Y=%d", bots_arg_size, bots_app_cutoff_value),
    arg_size = (1024, "Matrix Size"),
    arg_block = (32, "Matrix Block Size"),
    app_cutoff = (64, "Strassen Cutoff"),
    cutoff_default = 3,
    app_init = strassen_init,
    kernel = () -> strassen_main_par(C, A, B, bots_arg_size),
    kernel_seq = () -> strassen_main_seq(D, A, B, bots_arg_size),
    check_uses_seq_result = true,
    check = () -> compare_matrix(bots_arg_size, C, bots_arg_size, D, bots_arg_size))

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
