# PolyBench trmm: port of parallel-for/polybench/polybench-code/linear-algebra/blas/trmm/trmm.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((20, 30), (60, 80), (200, 240), (1000, 1200), (2000, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, A, B)
    @inbounds for i in 0:m-1
        for j in 0:i-1
            A[j+1, i+1] = DATA_TYPE((i + j) % m) / m
        end
        A[i+1, i+1] = 1.0
        for j in 0:n-1
            B[j+1, i+1] = DATA_TYPE((n + (i - j)) % n) / n
        end
    end
    return DATA_TYPE(1.5)
end

function print_array(m, n, B)
    polybench_dump_start()
    polybench_dump_begin("B")
    for i in 0:m-1, j in 0:n-1
        (i * m + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(B[j+1, i+1])
    end
    polybench_dump_end("B")
    polybench_dump_finish()
end

# i carries a dependence (row i reads the rows k > i before they are updated); the columns j are independent
function kernel_trmm(m, n, alpha, A, B)
    for i in 1:m
        @pragma "omp parallel for" for j in 1:n
            @inbounds begin
                for k in i+1:m
                    B[j, i] += A[i, k] * B[j, k]
                end
                B[j, i] = alpha * B[j, i]
            end
        end
    end
end

function main(args::Vector{String})
    m, n = M, N
    A = Array{DATA_TYPE}(undef, m, m)
    B = Array{DATA_TYPE}(undef, n, m)
    alpha = init_array(m, n, A, B)
    polybench_timed(kernel_trmm, m, n, alpha, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(m, n, B)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
