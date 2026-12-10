# KASTORS strassen: port of kastors/strassen/src/strassen-seq.c (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)
# `strassen_step` is also the `Depth >= cutoff_depth` branch of OptimizedStrassenMultiply_par.

# The quadrants of a call: offsets of A12, B12, C12, ..., C22 and, in its heap, of S1, ..., T1sMULT.
function quadrants(A::Int, B::Int, C::Int, QuadrantSize::Int, RowWidthA::Int, RowWidthB::Int, RowWidthC::Int)
    A12 = A + QuadrantSize
    B12 = B + QuadrantSize
    C12 = C + QuadrantSize
    A21 = A + (RowWidthA * QuadrantSize)
    B21 = B + (RowWidthB * QuadrantSize)
    C21 = C + (RowWidthC * QuadrantSize)
    A22 = A21 + QuadrantSize
    B22 = B21 + QuadrantSize
    C22 = C21 + QuadrantSize
    S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT = ntuple(k -> (k - 1) * QuadrantSize * QuadrantSize, 11)
    return (; A12, B12, C12, A21, B21, C21, A22, B22, C22, S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT)
end

# C = A x B with the 7 quadrant products computed by
# `multiply(Cv, C, Av, A, Bv, B, MatrixSize, RowWidthC, RowWidthA, RowWidthB)`.
function strassen_step(multiply::F, Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int, Bv::Vector{Float64},
                       B::Int, QuadrantSize::Int, RowWidthC::Int, RowWidthA::Int, RowWidthB::Int,
                       Heap::Vector{Float64}) where {F}
    (; A12, B12, C12, A21, B21, C21, A22, B22, C22, S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT) =
        quadrants(A, B, C, QuadrantSize, RowWidthA, RowWidthB, RowWidthC)

    @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
        Heap[S1+Row*QuadrantSize+Column+1] = Av[A21+RowWidthA*Row+Column+1] + Av[A22+RowWidthA*Row+Column+1]
        Heap[S2+Row*QuadrantSize+Column+1] = Heap[S1+Row*QuadrantSize+Column+1] - Av[A+RowWidthA*Row+Column+1]
        Heap[S4+Row*QuadrantSize+Column+1] = Av[A12+Row*RowWidthA+Column+1] - Heap[S2+QuadrantSize*Row+Column+1]
        Heap[S5+Row*QuadrantSize+Column+1] = Bv[B12+Row*RowWidthB+Column+1] - Bv[B+Row*RowWidthB+Column+1]
        Heap[S6+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Heap[S5+Row*QuadrantSize+Column+1]
        Heap[S8+Row*QuadrantSize+Column+1] = Heap[S6+Row*QuadrantSize+Column+1] - Bv[B21+Row*RowWidthB+Column+1]
        Heap[S3+Row*QuadrantSize+Column+1] = Av[A+RowWidthA*Row+Column+1] - Av[A21+RowWidthA*Row+Column+1]
        Heap[S7+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Bv[B12+Row*RowWidthB+Column+1]
    end

    # M2 = A x B
    multiply(Heap, M2, Av, A, Bv, B, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB)
    # M5 = S1 * S5
    multiply(Heap, M5, Heap, S1, Heap, S5, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize)
    # Step 1 of T1 = S2 x S6 + M2
    multiply(Heap, T1sMULT, Heap, S2, Heap, S6, QuadrantSize, QuadrantSize, QuadrantSize, QuadrantSize)
    # Step 1 of T2 = T1 + S3 x S7
    multiply(Cv, C22, Heap, S3, Heap, S7, QuadrantSize, RowWidthC, QuadrantSize, QuadrantSize)
    # Step 1 of C = M2 + A12 * B21
    multiply(Cv, C, Av, A12, Bv, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB)
    # Step 1 of C12 = S4 x B22 + T1 + M5
    multiply(Cv, C12, Heap, S4, Bv, B22, QuadrantSize, RowWidthC, QuadrantSize, RowWidthB)
    # Step 1 of C21 = T2 - A22 * S8
    multiply(Cv, C21, Av, A22, Heap, S8, QuadrantSize, RowWidthC, RowWidthA, QuadrantSize)

    @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
        Cv[C+RowWidthC*Row+Column+1] += Heap[M2+Row*QuadrantSize+Column+1]
        Cv[C12+RowWidthC*Row+Column+1] += Heap[M5+Row*QuadrantSize+Column+1] +
            Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
        Cv[C21+RowWidthC*Row+Column+1] = -Cv[C21+RowWidthC*Row+Column+1] + Cv[C22+RowWidthC*Row+Column+1] +
            Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
        Cv[C22+RowWidthC*Row+Column+1] += Heap[M5+Row*QuadrantSize+Column+1] +
            Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
    end
end

function OptimizedStrassenMultiply_seq(Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int,
                                       Bv::Vector{Float64}, B::Int, MatrixSize::Int, RowWidthC::Int,
                                       RowWidthA::Int, RowWidthB::Int, cutoff_size::Int)
    QuadrantSize = MatrixSize ÷ 2

    if MatrixSize <= cutoff_size
        MultiplyByDivideAndConquer(Cv, C, Av, A, Bv, B, MatrixSize, RowWidthC, RowWidthA, RowWidthB, 0)
        return
    end

    Heap = heap_alloc(QuadrantSize * QuadrantSize * NumberOfVariables)
    strassen_step(Cv, C, Av, A, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Heap) do Cv, C, Av, A, Bv, B,
                                                                                               n, rwc, rwa, rwb
        OptimizedStrassenMultiply_seq(Cv, C, Av, A, Bv, B, n, rwc, rwa, rwb, cutoff_size)
    end
    heap_free(Heap)
end

strassen_main_seq(A::Vector{Float64}, B::Vector{Float64}, C::Vector{Float64}, n::Int, cutoff_size::Int) =
    OptimizedStrassenMultiply_seq(C, 0, A, 0, B, 0, n, n, n, n, cutoff_size)
