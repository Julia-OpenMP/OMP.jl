# PolyBench trisolv: port of parallel-for/polybench/polybench-code/linear-algebra/solvers/trisolv/trisolv.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, L, x, b)
    @inbounds for i in 0:n-1
        x[i+1] = -999
        b[i+1] = i
        for j in 0:i
            L[j+1, i+1] = DATA_TYPE(i + n - j + 1) * 2 / n
        end
    end
end

function print_array(n, x)
    polybench_dump_start()
    polybench_dump_begin("x")
    for i in 0:n-1
        polybench_dump_value(x[i+1])
        i % 20 == 0 && polybench_dump_newline()
    end
    polybench_dump_end("x")
    polybench_dump_finish()
end

# i carries a dependence: only the j reduction (into x[i]) is parallel
function kernel_trisolv(n, L, x, b)
    for i in 1:n
        xi = b[i]
        @pragma "omp parallel for reduction(-: xi)" for j in 1:i-1
            @inbounds xi -= L[j, i] * x[j]
        end
        @inbounds x[i] = xi / L[i, i]
    end
end

function main(args::Vector{String})
    n = N
    L = Array{DATA_TYPE}(undef, n, n)
    x = Vector{DATA_TYPE}(undef, n)
    b = Vector{DATA_TYPE}(undef, n)
    init_array(n, L, x, b)
    polybench_timed(kernel_trisolv, n, L, x, b)
    POLYBENCH_DUMP_ARRAYS && print_array(n, x)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
