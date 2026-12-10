# KASTORS strassen: port of kastors/strassen/src/strassen-task-dep.c (GPL-2.0-or-later AND LicenseRef-MIT-Cilk)
# C depends on the pointer variables (A21, S1, ...), distinct in a call: their token is the first
# element of the quadrant they point to.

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
        @pragma "omp task depend(in: Av[A21+1], Av[A22+1]) depend(out: Heap[S1+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S1+Row*QuadrantSize+Column+1] = Av[A21+RowWidthA*Row+Column+1] + Av[A22+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp task depend(in: Heap[S1+1], Av[A+1]) depend(out: Heap[S2+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S2+Row*QuadrantSize+Column+1] = Heap[S1+Row*QuadrantSize+Column+1] - Av[A+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp task depend(in: Av[A12+1], Heap[S2+1]) depend(out: Heap[S4+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S4+Row*QuadrantSize+Column+1] = Av[A12+Row*RowWidthA+Column+1] - Heap[S2+QuadrantSize*Row+Column+1]
            end
        end

        @pragma "omp task depend(in: Bv[B12+1], Bv[B+1]) depend(out: Heap[S5+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S5+Row*QuadrantSize+Column+1] = Bv[B12+Row*RowWidthB+Column+1] - Bv[B+Row*RowWidthB+Column+1]
            end
        end

        @pragma "omp task depend(in: Bv[B22+1], Heap[S5+1]) depend(out: Heap[S6+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S6+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Heap[S5+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task depend(in: Heap[S6+1], Bv[B21+1]) depend(out: Heap[S8+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S8+Row*QuadrantSize+Column+1] = Heap[S6+Row*QuadrantSize+Column+1] - Bv[B21+Row*RowWidthB+Column+1]
            end
        end

        @pragma "omp task depend(in: Av[A+1], Av[A21+1]) depend(out: Heap[S3+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S3+Row*QuadrantSize+Column+1] = Av[A+RowWidthA*Row+Column+1] - Av[A21+RowWidthA*Row+Column+1]
            end
        end

        @pragma "omp task depend(in: Bv[B22+1], Bv[B12+1]) depend(out: Heap[S7+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Heap[S7+Row*QuadrantSize+Column+1] = Bv[B22+Row*RowWidthB+Column+1] - Bv[B12+Row*RowWidthB+Column+1]
            end
        end

        # M2 = A x B
        @pragma "omp task depend(in: Av[A+1], Bv[B+1]) depend(out: Heap[M2+1])" begin
            OptimizedStrassenMultiply_par(Heap, M2, Av, A, Bv, B, QuadrantSize, QuadrantSize, RowWidthA, RowWidthB,
                                          Depth + 1, cutoff_depth, cutoff_size)
        end
        # M5 = S1 * S5
        @pragma "omp task untied depend(in: Heap[S1+1], Heap[S5+1]) depend(out: Heap[M5+1])" begin
            OptimizedStrassenMultiply_par(Heap, M5, Heap, S1, Heap, S5, QuadrantSize, QuadrantSize, QuadrantSize,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of T1 = S2 x S6 + M2
        @pragma "omp task untied depend(in: Heap[S2+1], Heap[S6+1]) depend(out: Heap[T1sMULT+1])" begin
            OptimizedStrassenMultiply_par(Heap, T1sMULT, Heap, S2, Heap, S6, QuadrantSize, QuadrantSize,
                                          QuadrantSize, QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of T2 = T1 + S3 x S7
        @pragma "omp task untied depend(in: Heap[S3+1], Heap[S7+1]) depend(out: Cv[C22+1])" begin
            OptimizedStrassenMultiply_par(Cv, C22, Heap, S3, Heap, S7, QuadrantSize, RowWidthC, QuadrantSize,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C = M2 + A12 * B21
        @pragma "omp task untied depend(in: Av[A12+1], Bv[B21+1]) depend(out: Cv[C+1])" begin
            OptimizedStrassenMultiply_par(Cv, C, Av, A12, Bv, B21, QuadrantSize, RowWidthC, RowWidthA, RowWidthB,
                                          Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C12 = S4 x B22 + T1 + M5
        @pragma "omp task untied depend(in: Heap[S4+1], Bv[B22+1]) depend(out: Cv[C12+1])" begin
            OptimizedStrassenMultiply_par(Cv, C12, Heap, S4, Bv, B22, QuadrantSize, RowWidthC, QuadrantSize,
                                          RowWidthB, Depth + 1, cutoff_depth, cutoff_size)
        end
        # Step 1 of C21 = T2 - A22 * S8
        @pragma "omp task untied depend(in: Av[A22+1], Heap[S8+1]) depend(out: Cv[C21+1])" begin
            OptimizedStrassenMultiply_par(Cv, C21, Av, A22, Heap, S8, QuadrantSize, RowWidthC, RowWidthA,
                                          QuadrantSize, Depth + 1, cutoff_depth, cutoff_size)
        end

        @pragma "omp task depend(inout: Cv[C+1]) depend(in: Heap[M2+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C+RowWidthC*Row+Column+1] += Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task depend(inout: Cv[C12+1]) \
                          depend(in: Heap[M5+1], Heap[T1sMULT+1], Heap[M2+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C12+RowWidthC*Row+Column+1] += Heap[M5+Row*QuadrantSize+Column+1] +
                    Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task depend(inout: Cv[C21+1]) \
                          depend(in: Cv[C22+1], Heap[T1sMULT+1], Heap[M2+1]) private(Row, Column)" begin
            @inbounds for Row in 0:QuadrantSize-1, Column in 0:QuadrantSize-1
                Cv[C21+RowWidthC*Row+Column+1] = -Cv[C21+RowWidthC*Row+Column+1] + Cv[C22+RowWidthC*Row+Column+1] +
                    Heap[T1sMULT+Row*QuadrantSize+Column+1] + Heap[M2+Row*QuadrantSize+Column+1]
            end
        end

        @pragma "omp task depend(inout: Cv[C22+1]) \
                          depend(in: Heap[M5+1], Heap[T1sMULT+1], Heap[M2+1]) private(Row, Column)" begin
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
