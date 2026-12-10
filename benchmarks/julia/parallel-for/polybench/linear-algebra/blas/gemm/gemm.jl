# PolyBench gemm: port of parallel-for/polybench/polybench-code/linear-algebra/blas/gemm/gemm.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const NI, NJ, NK = polybench_dataset((20, 25, 30), (60, 70, 80), (200, 220, 240), (1000, 1100, 1200), (2000, 2300, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(ni, nj, nk, C, A, B)
    @inbounds for i in 0:ni-1, j in 0:nj-1
        C[j+1, i+1] = DATA_TYPE(i * j % ni) / ni
    end
    @inbounds for i in 0:ni-1, j in 0:nk-1
        A[j+1, i+1] = DATA_TYPE(i * (j + 1) % nk) / nk
    end
    @inbounds for i in 0:nk-1, j in 0:nj-1
        B[j+1, i+1] = DATA_TYPE(i * (j + 2) % nj) / nj
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(ni, nj, C)
    polybench_dump_start()
    polybench_dump_begin("C")
    for i in 0:ni-1, j in 0:nj-1
        (i * ni + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(C[j+1, i+1])
    end
    polybench_dump_end("C")
    polybench_dump_finish()
end

function kernel_gemm(ni, nj, nk, alpha, beta, C, A, B)
    @pragma "omp parallel for" for i in 1:ni
        @inbounds for j in 1:nj
            C[j, i] *= beta
        end
        @inbounds for k in 1:nk, j in 1:nj
            C[j, i] += alpha * A[k, i] * B[j, k]
        end
    end
end

function main(args::Vector{String})
    ni, nj, nk = NI, NJ, NK
    C = Array{DATA_TYPE}(undef, nj, ni)
    A = Array{DATA_TYPE}(undef, nk, ni)
    B = Array{DATA_TYPE}(undef, nj, nk)
    alpha, beta = init_array(ni, nj, nk, C, A, B)
    polybench_timed(kernel_gemm, ni, nj, nk, alpha, beta, C, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(ni, nj, C)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
