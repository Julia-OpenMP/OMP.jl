# PolyBench doitgen: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/doitgen/doitgen.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const NQ, NR, NP = polybench_dataset((8, 10, 12), (20, 25, 30), (40, 50, 60), (140, 150, 160), (220, 250, 270))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(nr, nq, np, A, C4)
    @inbounds for i in 0:nr-1, j in 0:nq-1, k in 0:np-1
        A[k+1, j+1, i+1] = DATA_TYPE((i * j + k) % np) / np
    end
    @inbounds for i in 0:np-1, j in 0:np-1
        C4[j+1, i+1] = DATA_TYPE(i * j % np) / np
    end
end

function print_array(nr, nq, np, A)
    polybench_dump_start()
    polybench_dump_begin("A")
    for i in 0:nr-1, j in 0:nq-1, k in 0:np-1
        (i * nq * np + j * np + k) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(A[k+1, j+1, i+1])
    end
    polybench_dump_end("A")
    polybench_dump_finish()
end

# sum is private to the iterations: one column of sum per thread
function kernel_doitgen(nr, nq, np, A, C4, sum)
    @pragma "omp parallel for" for r in 1:nr
        t = omp_get_thread_num() + 1
        @inbounds for q in 1:nq
            for p in 1:np
                sum[p, t] = DATA_TYPE(0.0)
                for s in 1:np
                    sum[p, t] += A[s, q, r] * C4[p, s]
                end
            end
            for p in 1:np
                A[p, q, r] = sum[p, t]
            end
        end
    end
end

function main(args::Vector{String})
    nr, nq, np = NR, NQ, NP
    A = Array{DATA_TYPE}(undef, np, nq, nr)
    sum = Array{DATA_TYPE}(undef, np, omp_get_max_threads())
    C4 = Array{DATA_TYPE}(undef, np, np)
    init_array(nr, nq, np, A, C4)
    polybench_timed(kernel_doitgen, nr, nq, np, A, C4, sum)
    POLYBENCH_DUMP_ARRAYS && print_array(nr, nq, np, A)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
