# KASTORS sparselu: port of kastors/sparselu/src/sparselu-task-dep.c (GPL-2.0-or-later)
# C depends on BENCH[k:submatrix_size*submatrix_size], a section of the pointer array that starts at
# cell k; runtimes match its start address, so the dependence is on the cell BENCH[k+1].

function sparselu_par_call(BENCH::Vector{Vector{Float32}}, matrix_size::Int, submatrix_size::Int)
    @pragma "omp parallel private(kk, ii, jj) shared(BENCH)" begin
        @pragma "omp single" begin
            for kk in 0:matrix_size-1
                @pragma "omp task firstprivate(kk) shared(BENCH) depend(inout: BENCH[kk*matrix_size+kk+1])" begin
                    lu0(BENCH[kk*matrix_size+kk+1], submatrix_size)
                end
                for jj in kk+1:matrix_size-1
                    if isassigned(BENCH, kk*matrix_size+jj+1)
                        @pragma "omp task firstprivate(kk, jj) shared(BENCH) \
                                          depend(in: BENCH[kk*matrix_size+kk+1]) \
                                          depend(inout: BENCH[kk*matrix_size+jj+1])" begin
                            fwd(BENCH[kk*matrix_size+kk+1], BENCH[kk*matrix_size+jj+1], submatrix_size)
                        end
                    end
                end
                for ii in kk+1:matrix_size-1
                    if isassigned(BENCH, ii*matrix_size+kk+1)
                        @pragma "omp task firstprivate(kk, ii) shared(BENCH) \
                                          depend(in: BENCH[kk*matrix_size+kk+1]) \
                                          depend(inout: BENCH[ii*matrix_size+kk+1])" begin
                            bdiv(BENCH[kk*matrix_size+kk+1], BENCH[ii*matrix_size+kk+1], submatrix_size)
                        end
                    end
                end

                for ii in kk+1:matrix_size-1
                    if isassigned(BENCH, ii*matrix_size+kk+1)
                        for jj in kk+1:matrix_size-1
                            if isassigned(BENCH, kk*matrix_size+jj+1)
                                if !isassigned(BENCH, ii*matrix_size+jj+1)
                                    BENCH[ii*matrix_size+jj+1] = allocate_clean_block(submatrix_size)
                                end
                                @pragma "omp task firstprivate(kk, jj, ii) shared(BENCH) \
                                                  depend(in: BENCH[ii*matrix_size+kk+1], BENCH[kk*matrix_size+jj+1]) \
                                                  depend(inout: BENCH[ii*matrix_size+jj+1])" begin
                                    bmod(BENCH[ii*matrix_size+kk+1], BENCH[kk*matrix_size+jj+1],
                                         BENCH[ii*matrix_size+jj+1], submatrix_size)
                                end
                            end
                        end
                    end
                end
            end
            @pragma "omp taskwait"
        end
    end
end
