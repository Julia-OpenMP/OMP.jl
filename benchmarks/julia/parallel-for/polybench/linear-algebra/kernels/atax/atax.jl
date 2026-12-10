# PolyBench atax: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/atax/atax.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((38, 42), (116, 124), (390, 410), (1900, 2100), (1800, 2200))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, A, x)
    fn = DATA_TYPE(n)
    @inbounds for i in 0:n-1
        x[i+1] = 1 + (i / fn)
    end
    @inbounds for i in 0:m-1, j in 0:n-1
        A[j+1, i+1] = DATA_TYPE((i + j) % n) / (5 * m)
    end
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

function kernel_atax(m, n, A, x, y, tmp)
    @pragma "omp parallel for" for i in 1:n
        @inbounds y[i] = 0
    end
    # every row i updates all of y: array reduction
    @pragma "omp parallel for reduction(+: y)" for i in 1:m
        @inbounds begin
            tmp[i] = DATA_TYPE(0.0)
            for j in 1:n
                tmp[i] = tmp[i] + A[j, i] * x[j]
            end
            for j in 1:n
                y[j] = y[j] + A[j, i] * tmp[i]
            end
        end
    end
end

function main(args::Vector{String})
    m, n = M, N
    A = Array{DATA_TYPE}(undef, n, m)
    x = Vector{DATA_TYPE}(undef, n)
    y = Vector{DATA_TYPE}(undef, n)
    tmp = Vector{DATA_TYPE}(undef, m)
    init_array(m, n, A, x)
    polybench_timed(kernel_atax, m, n, A, x, y, tmp)
    POLYBENCH_DUMP_ARRAYS && print_array(n, y)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
