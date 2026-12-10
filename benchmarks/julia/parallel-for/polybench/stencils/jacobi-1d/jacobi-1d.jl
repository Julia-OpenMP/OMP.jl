# PolyBench jacobi-1d: port of parallel-for/polybench/polybench-code/stencils/jacobi-1d/jacobi-1d.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TSTEPS, N = polybench_dataset((20, 30), (40, 120), (100, 400), (500, 2000), (1000, 4000))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, B)
    @inbounds for i in 0:n-1
        A[i+1] = (DATA_TYPE(i) + 2) / n
        B[i+1] = (DATA_TYPE(i) + 3) / n
    end
end

function print_array(n, A)
    polybench_dump_start()
    polybench_dump_begin("A")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(A[i+1])
    end
    polybench_dump_end("A")
    polybench_dump_finish()
end

function kernel_jacobi_1d(tsteps, n, A, B)
    for t in 1:tsteps
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds B[i] = 0.33333 * (A[i-1] + A[i] + A[i+1])
        end
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds A[i] = 0.33333 * (B[i-1] + B[i] + B[i+1])
        end
    end
end

function main(args::Vector{String})
    n, tsteps = N, TSTEPS
    A = Vector{DATA_TYPE}(undef, n)
    B = Vector{DATA_TYPE}(undef, n)
    init_array(n, A, B)
    polybench_timed(kernel_jacobi_1d, tsteps, n, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(n, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
