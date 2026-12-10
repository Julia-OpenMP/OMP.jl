# PolyBench gramschmidt: port of parallel-for/polybench/polybench-code/linear-algebra/solvers/gramschmidt/gramschmidt.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const M, N = polybench_dataset((20, 30), (60, 80), (200, 240), (1000, 1200), (2000, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(m, n, A, R, Q)
    @inbounds for i in 0:m-1, j in 0:n-1
        A[j+1, i+1] = ((DATA_TYPE((i * j) % m) / m) * 100) + 10
        Q[j+1, i+1] = 0.0
    end
    @inbounds for i in 0:n-1, j in 0:n-1
        R[j+1, i+1] = 0.0
    end
end

function print_array(m, n, A, R, Q)
    polybench_dump_start()
    polybench_dump_begin("R")
    for i in 0:n-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(R[j+1, i+1])
    end
    polybench_dump_end("R")
    polybench_dump_begin("Q")
    for i in 0:m-1, j in 0:n-1
        (i * n + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(Q[j+1, i+1])
    end
    polybench_dump_end("Q")
    polybench_dump_finish()
end

# k carries a dependence; in a step, the column Q[:][k] and the columns j > k are parallel
function kernel_gramschmidt(m, n, A, R, Q)
    for k in 1:n
        nrm = DATA_TYPE(0.0)
        @inbounds for i in 1:m
            nrm += A[k, i] * A[k, i]
        end
        R[k, k] = sqrt(nrm)
        @pragma "omp parallel for" for i in 1:m
            @inbounds Q[k, i] = A[k, i] / R[k, k]
        end
        @pragma "omp parallel for" for j in k+1:n
            @inbounds begin
                R[j, k] = DATA_TYPE(0.0)
                for i in 1:m
                    R[j, k] += Q[k, i] * A[j, i]
                end
                for i in 1:m
                    A[j, i] = A[j, i] - Q[k, i] * R[j, k]
                end
            end
        end
    end
end

function main(args::Vector{String})
    m, n = M, N
    A = Array{DATA_TYPE}(undef, n, m)
    R = Array{DATA_TYPE}(undef, n, n)
    Q = Array{DATA_TYPE}(undef, n, m)
    init_array(m, n, A, R, Q)
    polybench_timed(kernel_gramschmidt, m, n, A, R, Q)
    POLYBENCH_DUMP_ARRAYS && print_array(m, n, A, R, Q)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
