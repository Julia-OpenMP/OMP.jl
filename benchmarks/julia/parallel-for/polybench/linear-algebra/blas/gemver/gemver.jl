# PolyBench gemver: port of parallel-for/polybench/polybench-code/linear-algebra/blas/gemver/gemver.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, u1, v1, u2, v2, w, x, y, z)
    fn = DATA_TYPE(n)
    @inbounds for i in 0:n-1
        u1[i+1] = i
        u2[i+1] = ((i + 1) / fn) / 2.0
        v1[i+1] = ((i + 1) / fn) / 4.0
        v2[i+1] = ((i + 1) / fn) / 6.0
        y[i+1] = ((i + 1) / fn) / 8.0
        z[i+1] = ((i + 1) / fn) / 9.0
        x[i+1] = 0.0
        w[i+1] = 0.0
        for j in 0:n-1
            A[j+1, i+1] = DATA_TYPE(i * j % n) / n
        end
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(n, w)
    polybench_dump_start()
    polybench_dump_begin("w")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(w[i+1])
    end
    polybench_dump_end("w")
    polybench_dump_finish()
end

function kernel_gemver(n, alpha, beta, A, u1, v1, u2, v2, w, x, y, z)
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            A[j, i] = A[j, i] + u1[i] * v1[j] + u2[i] * v2[j]
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            x[i] = x[i] + beta * A[i, j] * y[j]
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds x[i] = x[i] + z[i]
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            w[i] = w[i] + alpha * A[j, i] * x[j]
        end
    end
end

function main(args::Vector{String})
    n = N
    A = Array{DATA_TYPE}(undef, n, n)
    u1, v1, u2, v2, w, x, y, z = (Vector{DATA_TYPE}(undef, n) for _ in 1:8)
    alpha, beta = init_array(n, A, u1, v1, u2, v2, w, x, y, z)
    polybench_timed(kernel_gemver, n, alpha, beta, A, u1, v1, u2, v2, w, x, y, z)
    POLYBENCH_DUMP_ARRAYS && print_array(n, w)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
