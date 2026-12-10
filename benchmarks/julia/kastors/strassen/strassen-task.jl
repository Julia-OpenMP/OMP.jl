# KASTORS strassen: port of kastors/strassen/src/strassen-task.c (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)

function OptimizedStrassenMultiply_par(Cv::Vector{Float64}, C::Int, Av::Vector{Float64}, A::Int,
                                       Bv::Vector{Float64}, B::Int, MatrixSize::Int, RowWidthC::Int,
                                       RowWidthA::Int, RowWidthB::Int, Depth::Int, cutoff_depth::Int,
                                       cutoff_size::Int)
    QuadrantSize = MatrixSize >> 1
    QuadrantSizeInElements = QuadrantSize * QuadrantSize

    if MatrixSize <= cutoff_size
        MultiplyByDivideAndConquer(Cv, C, Av, A, Bv, B, MatrixSize, RowWidthC, RowWidthA, RowWidthB, 0)
        return
    end

    Heap = heap_alloc(QuadrantSizeInElements * NumberOfVariables)
    (; A12, B12, C12, A21, B21, C21, A22, B22, C22, S1, S2, S3, S4, S5, S6, S7, S8, M2, M5, T1sMULT) =
        quadrants(A, B, C, QuadrantSize, RowWidthA, RowWidthB, RowWidthC)

    if Depth < cutoff_depth
        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S1+Row*QuadrantSize+Column+1] = Av[A21+RowWidthA*Row+Column+1] + Av[A22+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S2+Row*QuadrantSize+Column+1] = Heap[S1+Row*QuadrantSize+Column+1] - Av[A+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S4+Row*QuadrantSize+Column+1] = Av[A12+Row*RowWidthA+Column+1] - Heap[S2+QuadrantSize*Row+Column+1]
            end
        end

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S5+Row*QuadrantSize+Column+1] = Bv[B12+Row*RowWidthB+Column+1] - Bv[B+Row*RowWidthB+Column+1]
            end
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S6+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Heap[S5+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S8+Row*QuadrantSize+Column+1] = Heap[S6+Row*QuadrantSize+Column+1] - Bv[B21+Row*RowWidthB+Column+1]
            end
        end

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S3+Row*QuadrantSize+Column+1] = Av[A+RowWidthA*Row+Column+1] - Av[A21+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S7+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Bv[B12+Row*RowWidthB+Column+1]
            end
        end

        @pragma "omp taskwait"

        # M2 = A x B
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Heap, M2, Av, A, Bv, B, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB,
                                          Depth + 1, cutoff_depth, cutoff_size)
        end
        # M5 = S1 * S5
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Heap, M5, Heap, S1, Heap, S5, QuadrantSize, QuadrantSize, QuadrantSize,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of T1 = S2 x S6 + M2
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Heap, T1sMULT, Heap, S2, Heap, S6, QuadrantSize, QuadrantSize,
                                          QuadrantSize, QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of T2 = T1 + S3 x S7
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Cv, C22, Heap, S3, Heap, S7, QuadrantSize, RowWidthC, QuadrantSize,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C = M2 + A12 * B21
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Cv, C, Av, A12, Bv, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB,
                                          Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C12 = S4 x B22 + T1 + M5
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Cv, C12, Heap, S4, Bv, B22, QuadrantSize, RowWidthC, QuadrantSize,
                                          RowWidthB, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C21 = T2 - A22 * S8
        @pragma "omp task untied" begin
            OptimizedStrassenMultiply_par(Cv, C21, Av, A22, Heap, S8, QuadrantSize, RowWidthC, RowWidthA,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C+RowWidthC*Row+Column+1] += Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C12+RowWidthC*Row+Column+1] += Heap[M5+Row*QuadrantSize+Column+1] +
                    Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C21+RowWidthC*Row+Column+1] = -Cv[C21+RowWidthC*Row+Column+1] + Cv[C22+RowWidthC*Row+Column+1] +
                    Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp taskwait"

        @pragma "omp task private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C22+RowWidthC*Row+Column+1] += Heap[M5+Row*QuadrantSize+Column+1] +
                    Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp taskwait"
    else
        strassen_step(Cv, C, Av, A, Bv, B, QuadrantSize, RowWidthC, RowWidthA, RowWidthB, Heap) do Cv, C, Av, A, Bv,
                                                                                                   B, n, rwc, rwa, rwb
            OptimizedStrassenMultiply_par(Cv, C, Av, A, Bv, B, n, rwc, rwa, rwb, Depth + 1, cutoff_depth, cutoff_size)
        end
    end
    heap_free(Heap)
end

function strassen_main_par(A::Vector{Float64}, B::Vector{Float64}, C::Vector{Float64}, n::Int, cutoff_size::Int,
                           cutoff_depth::Int)
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            OptimizedStrassenMultiply_par(C, 0, A, 0, B, 0, n, n, n, n, 1, cutoff_depth, cutoff_size)
        end
    end
end
