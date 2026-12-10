# KASTORS sparselu: port of kastors/sparselu/src/sparselu-task.c (GPL-2.0-or-later)

function sparselu_par_call(BENCH::Vector{Vector{Float32}}, matrix_size::Int, submatrix_size::Int)
    @pragma "omp parallel" begin
        @pragma "omp single nowait" begin
            for kk in 0:matrix_size-1
                lu0(BENCH[kk*matrix_size+kk+1], submatrix_size)
                for jj in kk+1:matrix_size-1
                    if isassigned(BENCH, kk*matrix_size+jj+1)
                        @pragma "omp task untied firstprivate(kk, jj) shared(BENCH)" begin
                            fwd(BENCH[kk*matrix_size+kk+1], BENCH[kk*matrix_size+jj+1], submatrix_size)
                        end
                    end
                end
                for ii in kk+1:matrix_size-1
                    if isassigned(BENCH, ii*matrix_size+kk+1)
                        @pragma "omp task untied firstprivate(kk, ii) shared(BENCH)" begin
                            bdiv(BENCH[kk*matrix_size+kk+1], BENCH[ii*matrix_size+kk+1], submatrix_size)
                        end
                    end
                end

                @pragma "omp taskwait"

                for ii in kk+1:matrix_size-1
                    if isassigned(BENCH, ii*matrix_size+kk+1)
                        for jj in kk+1:matrix_size-1
                            if isassigned(BENCH, kk*matrix_size+jj+1)
                                @pragma "omp task untied firstprivate(kk, jj, ii) shared(BENCH)" begin
                                    if !isassigned(BENCH, ii*matrix_size+jj+1)
                                        BENCH[ii*matrix_size+jj+1] = allocate_clean_block(submatrix_size)
                                    end
                                    bmod(BENCH[ii*matrix_size+kk+1], BENCH[kk*matrix_size+jj+1],
                                         BENCH[ii*matrix_size+jj+1], submatrix_size)
                                end
                            end
                        end
                    end
                end

                @pragma "omp taskwait"
            end
        end
    end
end
