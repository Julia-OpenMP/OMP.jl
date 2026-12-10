# PolyBench jacobi-2d: port of parallel-for/polybench/polybench-code/stencils/jacobi-2d/jacobi-2d.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TSTEPS, N = polybench_dataset((20, 30), (40, 90), (100, 250), (500, 1300), (1000, 2800))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, B)
    @inbounds for i in 0:n-1, j in 0:n-1
        A[j+1, i+1] = (DATA_TYPE(i) * (j + 2) + 2) / n
        B[j+1, i+1] = (DATA_TYPE(i) * (j + 3) + 3) / n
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

function kernel_jacobi_2d(tsteps, n, A, B)
    for t in 1:tsteps
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds for j in 2:n-1
                B[j, i] = DATA_TYPE(0.2) * (A[j, i] + A[j-1, i] + A[1+j, i] + A[j, 1+i] + A[j, i-1])
            end
        end
        @pragma "omp parallel for" for i in 2:n-1
            @inbounds for j in 2:n-1
                A[j, i] = DATA_TYPE(0.2) * (B[j, i] + B[j-1, i] + B[1+j, i] + B[j, 1+i] + B[j, i-1])
            end
        end
    end
end

function main(args::Vector{String})
    n, tsteps = N, TSTEPS
    A = Array{DATA_TYPE}(undef, n, n)
    B = Array{DATA_TYPE}(undef, n, n)
    init_array(n, A, B)
    polybench_timed(kernel_jacobi_2d, tsteps, n, A, B)
    POLYBENCH_DUMP_ARRAYS && print_array(n, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
