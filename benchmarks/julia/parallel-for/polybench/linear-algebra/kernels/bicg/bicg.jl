# PolyBench bicg: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/bicg/bicg.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((38, 42), (116, 124), (390, 410), (1900, 2100), (1800, 2200))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, A, r, p)
    @inbounds for i in 0:m-1
        p[i+1] = DATA_TYPE(i % m) / m
    end
    @inbounds for i in 0:n-1
        r[i+1] = DATA_TYPE(i % n) / n
        for j in 0:m-1
            A[j+1, i+1] = DATA_TYPE(i * (j + 1) % n) / n
        end
    end
end

function print_array(m, n, s, q)
    polybench_dump_start()
    polybench_dump_begin("s")
    for i in 0:m-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(s[i+1])
    end
    polybench_dump_end("s")
    polybench_dump_begin("q")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(q[i+1])
    end
    polybench_dump_end("q")
    polybench_dump_finish()
end

function kernel_bicg(m, n, A, s, q, p, r)
    @pragma "omp parallel for" for i in 1:m
        @inbounds s[i] = 0
    end
    # every row i updates all of s: array reduction
    @pragma "omp parallel for reduction(+: s)" for i in 1:n
        @inbounds begin
            q[i] = DATA_TYPE(0.0)
            for j in 1:m
                s[j] = s[j] + r[i] * A[j, i]
                q[i] = q[i] + A[j, i] * p[j]
            end
        end
    end
end

function main(args::Vector{String})
    n, m = N, M
    A = Array{DATA_TYPE}(undef, m, n)
    s = Vector{DATA_TYPE}(undef, m)
    q = Vector{DATA_TYPE}(undef, n)
    p = Vector{DATA_TYPE}(undef, m)
    r = Vector{DATA_TYPE}(undef, n)
    init_array(m, n, A, r, p)
    polybench_timed(kernel_bicg, m, n, A, s, q, p, r)
    POLYBENCH_DUMP_ARRAYS && print_array(m, n, s, q)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
