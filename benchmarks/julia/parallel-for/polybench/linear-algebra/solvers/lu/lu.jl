# PolyBench lu: port of parallel-for/polybench/polybench-code/linear-algebra/solvers/lu/lu.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A)
    @inbounds for i in 0:n-1
        for j in 0:i
            A[j+1, i+1] = DATA_TYPE(-j % n) / n + 1
        end
        for j in i+1:n-1
            A[j+1, i+1] = 0
        end
        A[i+1, i+1] = 1
    end
    # make the matrix positive semi-definite (as cholesky)
    B = Array{DATA_TYPE}(undef, n, n)
    @inbounds for r in 1:n, s in 1:n
        B[s, r] = 0
    end
    @inbounds for t in 1:n, r in 1:n, s in 1:n
        B[s, r] += A[t, r] * A[t, s]
    end
    @inbounds for r in 1:n, s in 1:n
        A[s, r] = B[s, r]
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

# i carries a dependence; in a step, the j < i loop is a chain (A[i][k], k < j) and the j >= i loop is parallel
function kernel_lu(n, A)
    for i in 1:n
        @inbounds for j in 1:i-1
            for k in 1:j-1
                A[j, i] -= A[k, i] * A[j, k]
            end
            A[j, i] /= A[j, j]
        end
        @pragma "omp parallel for" for j in i:n
            @inbounds for k in 1:i-1
                A[j, i] -= A[k, i] * A[j, k]
            end
        end
    end
end

function main(args::Vector{String})
    n = N
    A = Array{DATA_TYPE}(undef, n, n)
    init_array(n, A)
    polybench_timed(kernel_lu, n, A)
    POLYBENCH_DUMP_ARRAYS && print_array(n, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
