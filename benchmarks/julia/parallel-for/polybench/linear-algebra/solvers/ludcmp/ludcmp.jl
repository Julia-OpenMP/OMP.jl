# PolyBench ludcmp: port of parallel-for/polybench/polybench-code/linear-algebra/solvers/ludcmp/ludcmp.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(40, 120, 400, 2000, 4000)
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(n, A, b, x, y)
    fn = DATA_TYPE(n)
    @inbounds for i in 0:n-1
        x[i+1] = 0
        y[i+1] = 0
        b[i+1] = (i + 1) / fn / 2.0 + 4
    end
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

function print_array(n, x)
    polybench_dump_start()
    polybench_dump_begin("x")
    for i in 0:n-1
        i % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(x[i+1])
    end
    polybench_dump_end("x")
    polybench_dump_finish()
end

# LU as lu.jl (parallel j >= i loop); the substitutions carry dependences on i: their j loops are reductions
function kernel_ludcmp(n, A, b, x, y)
    for i in 1:n
        @inbounds for j in 1:i-1
            w = A[j, i]
            for k in 1:j-1
                w -= A[k, i] * A[j, k]
            end
            A[j, i] = w / A[j, j]
        end
        @pragma "omp parallel for" for j in i:n
            @inbounds begin
                w = A[j, i]
                for k in 1:i-1
                    w -= A[k, i] * A[j, k]
                end
                A[j, i] = w
            end
        end
    end
    for i in 1:n
        w = b[i]
        @pragma "omp parallel for reduction(-: w)" for j in 1:i-1
            @inbounds w -= A[j, i] * y[j]
        end
        y[i] = w
    end
    for i in n:-1:1
        w = y[i]
        @pragma "omp parallel for reduction(-: w)" for j in i+1:n
            @inbounds w -= A[j, i] * x[j]
        end
        @inbounds x[i] = w / A[i, i]
    end
end

function main(args::Vector{String})
    n = N
    A = Array{DATA_TYPE}(undef, n, n)
    b, x, y = (Vector{DATA_TYPE}(undef, n) for _ in 1:3)
    init_array(n, A, b, x, y)
    polybench_timed(kernel_ludcmp, n, A, b, x, y)
    POLYBENCH_DUMP_ARRAYS && print_array(n, x)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
