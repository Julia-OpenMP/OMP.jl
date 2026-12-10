# PolyBench gesummv: port of parallel-for/polybench/polybench-code/linear-algebra/blas/gesummv/gesummv.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(30, 90, 250, 1300, 2800)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, B, x)
    @inbounds for i in 0:n-1
        x[i+1] = DATA_TYPE(i % n) / n
        for j in 0:n-1
            A[j+1, i+1] = DATA_TYPE(i * j % n) / n
            B[j+1, i+1] = DATA_TYPE(i * j % n) / n
        end
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(n, y)
    polybench_dump_start()
    polybench_dump_begin("y")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(y[i+1])
    end
    polybench_dump_end("y")
    polybench_dump_finish()
end

function kernel_gesummv(n, alpha, beta, A, B, tmp, x, y)
    @pragma "omp parallel for" for i in 1:n
        @inbounds begin
            tmp[i] = DATA_TYPE(0.0)
            y[i] = DATA_TYPE(0.0)
            for j in 1:n
                tmp[i] = A[j, i] * x[j] + tmp[i]
                y[i] = B[j, i] * x[j] + y[i]
            end
            y[i] = alpha * tmp[i] + beta * y[i]
        end
    end
end

function main(args::Vector{String})
    n = N
    A = Array{DATA_TYPE}(undef, n, n)
    B = Array{DATA_TYPE}(undef, n, n)
    tmp, x, y = (Vector{DATA_TYPE}(undef, n) for _ in 1:3)
    alpha, beta = init_array(n, A, B, x)
    polybench_timed(kernel_gesummv, n, alpha, beta, A, B, tmp, x, y)
    POLYBENCH_DUMP_ARRAYS && print_array(n, y)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
