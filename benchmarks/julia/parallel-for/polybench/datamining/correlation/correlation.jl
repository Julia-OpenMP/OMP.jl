# PolyBench correlation: port of parallel-for/polybench/polybench-code/datamining/correlation/correlation.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((28, 32), (80, 100), (240, 260), (1200, 1400), (2600, 3000))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, data)
    @inbounds for i in 0:N-1, j in 0:M-1
        data[j+1, i+1] = DATA_TYPE(i * j) / M + i
    end
    return DATA_TYPE(N)
end

function print_array(m, corr)
    polybench_dump_start()
    polybench_dump_begin("corr")
    for i in 0:m-1, j in 0:m-1
        (i * m + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(corr[j+1, i+1])
    end
    polybench_dump_end("corr")
    polybench_dump_finish()
end

function kernel_correlation(m, n, float_n, data, corr, mean, stddev)
    eps = DATA_TYPE(0.1)
    @pragma "omp parallel for" for j in 1:m
        @inbounds begin
            mean[j] = DATA_TYPE(0.0)
            for i in 1:n
                mean[j] += data[j, i]
            end
            mean[j] /= float_n
        end
    end
    @pragma "omp parallel for" for j in 1:m
        @inbounds begin
            stddev[j] = DATA_TYPE(0.0)
            for i in 1:n
                stddev[j] += (data[j, i] - mean[j]) * (data[j, i] - mean[j])
            end
            stddev[j] /= float_n
            stddev[j] = sqrt(stddev[j])
            stddev[j] = stddev[j] <= eps ? DATA_TYPE(1.0) : stddev[j]
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:m
            data[j, i] -= mean[j]
            data[j, i] /= sqrt(float_n) * stddev[j]
        end
    end
    @pragma "omp parallel for" for i in 1:m-1
        @inbounds begin
            corr[i, i] = DATA_TYPE(1.0)
            for j in i+1:m
                corr[j, i] = DATA_TYPE(0.0)
                for k in 1:n
                    corr[j, i] += data[i, k] * data[j, k]
                end
                corr[i, j] = corr[j, i]
            end
        end
    end
    corr[m, m] = DATA_TYPE(1.0)
end

function main(args::Vector{String})
    n, m = N, M
    data = Array{DATA_TYPE}(undef, m, n)
    corr = Array{DATA_TYPE}(undef, m, m)
    mean = Vector{DATA_TYPE}(undef, m)
    stddev = Vector{DATA_TYPE}(undef, m)
    float_n = init_array(m, n, data)
    polybench_timed(kernel_correlation, m, n, float_n, data, corr, mean, stddev)
    POLYBENCH_DUMP_ARRAYS && print_array(m, corr)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
