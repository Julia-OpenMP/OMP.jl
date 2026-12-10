# PolyBench floyd-warshall: port of parallel-for/polybench/polybench-code/medley/floyd-warshall/floyd-warshall.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(60, 180, 500, 2800, 5600)
const DATA_TYPE = polybench_data_type(:INT)

function init_array(n, path)
    @inbounds for i in 0:n-1, j in 0:n-1
        path[j+1, i+1] = i * j % 7 + 1
        if (i + j) % 13 == 0 || (i + j) % 7 == 0 || (i + j) % 11 == 0
            path[j+1, i+1] = 999
        end
    end
end

function print_array(n, path)
    polybench_dump_start()
    polybench_dump_begin("path")
    for i in 0:n-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(path[j+1, i+1])
    end
    polybench_dump_end("path")
    polybench_dump_finish()
end

# k carries a dependence; in a step, the rows i are parallel
function kernel_floyd_warshall(n, path)
    for k in 1:n
        @pragma "omp parallel for" for i in 1:n
            @inbounds for j in 1:n
                # stores only the shorter paths (C stores path[i][j] back): row k, read by all
                # threads, is then never written as path[k][k] > 0
                s = path[k, i] + path[j, k]
                path[j, i] < s || (path[j, i] = s)
            end
        end
    end
end

function main(args::Vector{String})
    n = N
    path = Array{DATA_TYPE}(undef, n, n)
    init_array(n, path)
    polybench_timed(kernel_floyd_warshall, n, path)
    POLYBENCH_DUMP_ARRAYS && print_array(n, path)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
