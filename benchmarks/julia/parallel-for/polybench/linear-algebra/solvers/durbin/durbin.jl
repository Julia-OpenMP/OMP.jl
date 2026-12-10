# PolyBench durbin: port of parallel-for/polybench/polybench-code/linear-algebra/solvers/durbin/durbin.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, r)
    @inbounds for i in 0:n-1
        r[i+1] = n + 1 - i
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

# k carries a dependence; in a step, z and the copy back to y are parallel
function kernel_durbin(n, r, y)
    z = Vector{DATA_TYPE}(undef, n)
    y[1] = -r[1]
    beta = DATA_TYPE(1.0)
    alpha = -r[1]
    for k in 2:n
        beta = (1 - alpha * alpha) * beta
        sum = DATA_TYPE(0.0)
        @inbounds for i in 1:k-1
            sum += r[k-i] * y[i]
        end
        alpha = -(r[k] + sum) / beta
        # firstprivate: a shared alpha, assigned in the loop, would be captured in a Box
        @pragma "omp parallel for firstprivate(alpha)" for i in 1:k-1
            @inbounds z[i] = y[i] + alpha * y[k-i]
        end
        @pragma "omp parallel for" for i in 1:k-1
            @inbounds y[i] = z[i]
        end
        y[k] = alpha
    end
end

function main(args::Vector{String})
    n = N
    r = Vector{DATA_TYPE}(undef, n)
    y = Vector{DATA_TYPE}(undef, n)
    init_array(n, r)
    polybench_timed(kernel_durbin, n, r, y)
    POLYBENCH_DUMP_ARRAYS && print_array(n, y)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
