# PolyBench symm: port of parallel-for/polybench/polybench-code/linear-algebra/blas/symm/symm.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((20, 30), (60, 80), (200, 240), (1000, 1200), (2000, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, C, A, B)
    @inbounds for i in 0:m-1, j in 0:n-1
        C[j+1, i+1] = DATA_TYPE((i + j) % 100) / m
        B[j+1, i+1] = DATA_TYPE((n + i - j) % 100) / m
    end
    @inbounds for i in 0:m-1
        for j in 0:i
            A[j+1, i+1] = DATA_TYPE((i + j) % 100) / m
        end
        for j in i+1:m-1
            A[j+1, i+1] = -999
        end
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(m, n, C)
    polybench_dump_start()
    polybench_dump_begin("C")
    for i in 0:m-1, j in 0:n-1
        (i * m + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(C[j+1, i+1])
    end
    polybench_dump_end("C")
    polybench_dump_finish()
end

# i carries a dependence (C[k][j] for k < i); the columns j are independent
function kernel_symm(m, n, alpha, beta, C, A, B)
    for i in 1:m
        @pragma "omp parallel for" for j in 1:n
            @inbounds begin
                temp2 = DATA_TYPE(0)
                for k in 1:i-1
                    C[j, k] += alpha * B[j, i] * A[k, i]
                    temp2 += B[j, k] * A[k, i]
                end
                C[j, i] = beta * C[j, i] + alpha * B[j, i] * A[i, i] + alpha * temp2
            end
        end
    end
end

function main(args::Vector{String})
    m, n = M, N
    C = Array{DATA_TYPE}(undef, n, m)
    A = Array{DATA_TYPE}(undef, m, m)
    B = Array{DATA_TYPE}(undef, n, m)
    alpha, beta = init_array(m, n, C, A, B)
    polybench_timed(kernel_symm, m, n, alpha, beta, C, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(m, n, C)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
