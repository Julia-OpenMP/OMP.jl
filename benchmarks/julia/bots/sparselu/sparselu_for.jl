# BOTS sparselu (for version): port of bots/omp-tasks/sparselu/sparselu_for/{sparselu.c,app-desc.h} (GPL-2.0-or-later)
include(joinpath(@__DIR__, "sparselu.jl"))

function sparselu_par_call(BENCH::BlockMatrix)
    n = bots_arg_size
    @bots_message("Computing SparseLU Factorization (%dx%d matrix with %dx%d blocks) ",
                  n, n, bots_arg_size_1, bots_arg_size_1)
    @pragma "omp parallel private(kk)" begin
        for kk in 0:n-1
            @pragma "omp single" begin
                lu0(BENCH[kk*n+kk+1]::Block)
            end
            @pragma "omp for nowait" for jj in kk+1:n-1
                if BENCH[kk*n+jj+1] !== nothing
                    @pragma "omp task untied firstprivate(kk, jj) shared(BENCH)" begin
                        fwd(BENCH[kk*n+kk+1]::Block, BENCH[kk*n+jj+1]::Block)
                    end
                end
            end
            @pragma "omp for" for ii in kk+1:n-1
                if BENCH[ii*n+kk+1] !== nothing
                    @pragma "omp task untied firstprivate(kk, ii) shared(BENCH)" begin
                        bdiv(BENCH[kk*n+kk+1]::Block, BENCH[ii*n+kk+1]::Block)
                    end
                end
            end
            @pragma "omp for private(jj)" for ii in kk+1:n-1
                if BENCH[ii*n+kk+1] !== nothing
                    for jj in kk+1:n-1
                        if BENCH[kk*n+jj+1] !== nothing
                            @pragma "omp task untied firstprivate(kk, jj, ii) shared(BENCH)" begin
                                BENCH[ii*n+jj+1] === nothing && (BENCH[ii*n+jj+1] = allocate_clean_block())
                                bmod(BENCH[ii*n+kk+1]::Block, BENCH[kk*n+jj+1]::Block, BENCH[ii*n+jj+1]::Block)
                            end
                        end
                    end
                end
            end
        end
    end
    @bots_message(" completed!\n")
end

main(args) = bots_main(args; name = "SparseLU (For version)", kernel = () -> sparselu_par_call(BENCH), SPARSELU_APP...)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
