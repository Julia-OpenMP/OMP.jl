# PolyBench adi: port of parallel-for/polybench/polybench-code/stencils/adi/adi.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TSTEPS, N = polybench_dataset((20, 20), (40, 60), (100, 200), (500, 1000), (1000, 2000))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, u)
    @inbounds for i in 0:n-1, j in 0:n-1
        u[j+1, i+1] = DATA_TYPE(i + n - j) / n
    end
end

function print_array(n, u)
    polybench_dump_start()
    polybench_dump_begin("u")
    for i in 0:n-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(u[j+1, i+1])
    end
    polybench_dump_end("u")
    polybench_dump_finish()
end

# t carries a dependence; in a step, each sweep is parallel along i (column sweep, then row sweep)
function kernel_adi(tsteps, n, u, v, p, q)
    DX = DATA_TYPE(1.0) / DATA_TYPE(n)
    DY = DATA_TYPE(1.0) / DATA_TYPE(n)
    DT = DATA_TYPE(1.0) / DATA_TYPE(tsteps)
    B1 = DATA_TYPE(2.0)
    B2 = DATA_TYPE(1.0)
    mul1 = B1 * DT / (DX * DX)
    mul2 = B2 * DT / (DY * DY)

    a = -mul1 / DATA_TYPE(2.0)
    b = DATA_TYPE(1.0) + mul1
    c = a
    d = -mul2 / DATA_TYPE(2.0)
    e = DATA_TYPE(1.0) + mul2
    f = d

    for t in 1:tsteps
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds begin
                v[i, 1] = DATA_TYPE(1.0)
                p[1, i] = DATA_TYPE(0.0)
                q[1, i] = v[i, 1]
                for j in 2:n-1
                    p[j, i] = -c / (a * p[j-1, i] + b)
                    q[j, i] = (-d * u[i-1, j] + (DATA_TYPE(1.0) + DATA_TYPE(2.0) * d) * u[i, j] - f * u[i+1, j] -
                               a * q[j-1, i]) / (a * p[j-1, i] + b)
                end
                v[i, n] = DATA_TYPE(1.0)
                for j in n-1:-1:2
                    v[i, j] = p[j, i] * v[i, j+1] + q[j, i]
                end
            end
        end
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds begin
                u[1, i] = DATA_TYPE(1.0)
                p[1, i] = DATA_TYPE(0.0)
                q[1, i] = u[1, i]
                for j in 2:n-1
                    p[j, i] = -f / (d * p[j-1, i] + e)
                    q[j, i] = (-a * v[j, i-1] + (DATA_TYPE(1.0) + DATA_TYPE(2.0) * a) * v[j, i] - c * v[j, i+1] -
                               d * q[j-1, i]) / (d * p[j-1, i] + e)
                end
                u[n, i] = DATA_TYPE(1.0)
                for j in n-1:-1:2
                    u[j, i] = p[j, i] * u[j+1, i] + q[j, i]
                end
            end
        end
    end
end

function main(args::Vector{String})
    n, tsteps = N, TSTEPS
    u, v, p, q = (Array{DATA_TYPE}(undef, n, n) for _ in 1:4)
    init_array(n, u)
    polybench_timed(kernel_adi, tsteps, n, u, v, p, q)
    POLYBENCH_DUMP_ARRAYS && print_array(n, u)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
