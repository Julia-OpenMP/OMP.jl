# PolyBench covariance: port of parallel-for/polybench/polybench-code/datamining/covariance/covariance.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((28, 32), (80, 100), (240, 260), (1200, 1400), (2600, 3000))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, data)
    @inbounds for i in 0:N-1, j in 0:M-1
        data[j+1, i+1] = (DATA_TYPE(i) * j) / M
    end
    return DATA_TYPE(n)
end

function print_array(m, cov)
    polybench_dump_start()
    polybench_dump_begin("cov")
    for i in 0:m-1, j in 0:m-1
        (i * m + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(cov[j+1, i+1])
    end
    polybench_dump_end("cov")
    polybench_dump_finish()
end

function kernel_covariance(m, n, float_n, data, cov, mean)
    @pragma "omp parallel for" for j in 1:m
        @inbounds begin
            mean[j] = DATA_TYPE(0.0)
            for i in 1:n
                mean[j] += data[j, i]
            end
            mean[j] /= float_n
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:m
            data[j, i] -= mean[j]
        end
    end
    @pragma "omp parallel for" for i in 1:m
        @inbounds for j in i:m
            cov[j, i] = DATA_TYPE(0.0)
            for k in 1:n
                cov[j, i] += data[i, k] * data[j, k]
            end
            cov[j, i] /= (float_n - DATA_TYPE(1.0))
            cov[i, j] = cov[j, i]
        end
    end
end

function main(args::Vector{String})
    n, m = N, M
    data = Array{DATA_TYPE}(undef, m, n)
    cov = Array{DATA_TYPE}(undef, m, m)
    mean = Vector{DATA_TYPE}(undef, m)
    float_n = init_array(m, n, data)
    polybench_timed(kernel_covariance, m, n, float_n, data, cov, mean)
    POLYBENCH_DUMP_ARRAYS && print_array(m, cov)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
