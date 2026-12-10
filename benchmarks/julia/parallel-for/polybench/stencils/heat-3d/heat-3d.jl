# PolyBench heat-3d: port of parallel-for/polybench/polybench-code/stencils/heat-3d/heat-3d.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TSTEPS, N = polybench_dataset((20, 10), (40, 20), (100, 40), (500, 120), (1000, 200))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, B)
    @inbounds for i in 0:n-1, j in 0:n-1, k in 0:n-1
        A[k+1, j+1, i+1] = B[k+1, j+1, i+1] = DATA_TYPE(i + j + (n - k)) * 10 / n
    end
end

function print_array(n, A)
    polybench_dump_start()
    polybench_dump_begin("A")
    for i in 0:n-1, j in 0:n-1, k in 0:n-1
        (i * n * n + j * n + k) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(A[k+1, j+1, i+1])
    end
    polybench_dump_end("A")
    polybench_dump_finish()
end

function kernel_heat_3d(tsteps, n, A, B)
    for t in 1:TSTEPS
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds for j in 2:n-1, k in 2:n-1
                B[k, j, i] = DATA_TYPE(0.125) * (A[k, j, i+1] - DATA_TYPE(2.0) * A[k, j, i] + A[k, j, i-1]) +
                             DATA_TYPE(0.125) * (A[k, j+1, i] - DATA_TYPE(2.0) * A[k, j, i] + A[k, j-1, i]) +
                             DATA_TYPE(0.125) * (A[k+1, j, i] - DATA_TYPE(2.0) * A[k, j, i] + A[k-1, j, i]) +
                             A[k, j, i]
            end
        end
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds for j in 2:n-1, k in 2:n-1
                A[k, j, i] = DATA_TYPE(0.125) * (B[k, j, i+1] - DATA_TYPE(2.0) * B[k, j, i] + B[k, j, i-1]) +
                             DATA_TYPE(0.125) * (B[k, j+1, i] - DATA_TYPE(2.0) * B[k, j, i] + B[k, j-1, i]) +
                             DATA_TYPE(0.125) * (B[k+1, j, i] - DATA_TYPE(2.0) * B[k, j, i] + B[k-1, j, i]) +
                             B[k, j, i]
            end
        end
    end
end

function main(args::Vector{String})
    n, tsteps = N, TSTEPS
    A = Array{DATA_TYPE}(undef, n, n, n)
    B = Array{DATA_TYPE}(undef, n, n, n)
    init_array(n, A, B)
    polybench_timed(kernel_heat_3d, tsteps, n, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(n, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
