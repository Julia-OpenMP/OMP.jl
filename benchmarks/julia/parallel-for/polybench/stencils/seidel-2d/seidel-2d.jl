# PolyBench seidel-2d: port of parallel-for/polybench/polybench-code/stencils/seidel-2d/seidel-2d.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TSTEPS, N = polybench_dataset((20, 40), (40, 120), (100, 400), (500, 2000), (1000, 4000))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A)
    @inbounds for i in 0:n-1, j in 0:n-1
        A[j+1, i+1] = (DATA_TYPE(i) * (j + 2) + 2) / n
    end
end

function print_array(n, A)
    polybench_dump_start()
    polybench_dump_begin("A")
    for i in 0:n-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(A[j+1, i+1])
    end
    polybench_dump_end("A")
    polybench_dump_finish()
end

# sequential: the in-place sweep reads the new A[i-1][*] and A[i][j-1], so neither i nor j is parallel
function kernel_seidel_2d(tsteps, n, A)
    @inbounds for t in 0:tsteps-1, i in 2:n-1, j in 2:n-1
        A[j, i] = (A[j-1, i-1] + A[j, i-1] + A[j+1, i-1] +
                   A[j-1, i] + A[j, i] + A[j+1, i] +
                   A[j-1, i+1] + A[j, i+1] + A[j+1, i+1]) / DATA_TYPE(9.0)
    end
end

function main(args::Vector{String})
    n, tsteps = N, TSTEPS
    A = Array{DATA_TYPE}(undef, n, n)
    init_array(n, A)
    polybench_timed(kernel_seidel_2d, tsteps, n, A)
    POLYBENCH_DUMP_ARRAYS && print_array(n, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
