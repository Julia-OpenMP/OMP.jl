# PolyBench mvt: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/mvt/mvt.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, x1, x2, y_1, y_2, A)
    @inbounds for i in 0:n-1
        x1[i+1] = DATA_TYPE(i % n) / n
        x2[i+1] = DATA_TYPE((i + 1) % n) / n
        y_1[i+1] = DATA_TYPE((i + 3) % n) / n
        y_2[i+1] = DATA_TYPE((i + 4) % n) / n
        for j in 0:n-1
            A[j+1, i+1] = DATA_TYPE(i * j % n) / n
        end
    end
end

function print_array(n, x1, x2)
    polybench_dump_start()
    polybench_dump_begin("x1")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(x1[i+1])
    end
    polybench_dump_end("x1")
    polybench_dump_begin("x2")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(x2[i+1])
    end
    polybench_dump_end("x2")
    polybench_dump_finish()
end

function kernel_mvt(n, x1, x2, y_1, y_2, A)
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            x1[i] = x1[i] + A[j, i] * y_1[j]
        end
    end
    @pragma "omp parallel for" for i in 1:n
        @inbounds for j in 1:n
            x2[i] = x2[i] + A[i, j] * y_2[j]
        end
    end
end

function main(args::Vector{String})
    n = N
    A = Array{DATA_TYPE}(undef, n, n)
    x1, x2, y_1, y_2 = (Vector{DATA_TYPE}(undef, n) for _ in 1:4)
    init_array(n, x1, x2, y_1, y_2, A)
    polybench_timed(kernel_mvt, n, x1, x2, y_1, y_2, A)
    POLYBENCH_DUMP_ARRAYS && print_array(n, x1, x2)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
