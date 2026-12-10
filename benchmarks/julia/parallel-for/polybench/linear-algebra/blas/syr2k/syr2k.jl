# PolyBench syr2k: port of parallel-for/polybench/polybench-code/linear-algebra/blas/syr2k/syr2k.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((20, 30), (60, 80), (200, 240), (1000, 1200), (2000, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, m, C, A, B)
    @inbounds for i in 0:n-1, j in 0:m-1
        A[j+1, i+1] = DATA_TYPE(i * j % n) / n
        B[j+1, i+1] = DATA_TYPE(i * j % m) / m
    end
    @inbounds for i in 0:n-1, j in 0:n-1
        C[j+1, i+1] = DATA_TYPE(i * j % n) / m
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(n, C)
    polybench_dump_start()
    polybench_dump_begin("C")
    for i in 0:n-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(C[j+1, i+1])
    end
    polybench_dump_end("C")
    polybench_dump_finish()
end

function kernel_syr2k(n, m, alpha, beta, C, A, B)
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            C[j, i] *= beta
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for k in 1:m, j in 1:n
            C[j, i] += A[k, j] * alpha * B[k, i] + B[k, j] * alpha * A[k, i]
        end
    end
end

function main(args::Vector{String})
    n, m = N, M
    C = Array{DATA_TYPE}(undef, n, n)
    A = Array{DATA_TYPE}(undef, m, n)
    B = Array{DATA_TYPE}(undef, m, n)
    alpha, beta = init_array(n, m, C, A, B)
    polybench_timed(kernel_syr2k, n, m, alpha, beta, C, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(n, C)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
