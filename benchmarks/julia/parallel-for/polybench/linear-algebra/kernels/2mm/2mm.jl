# PolyBench 2mm: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/2mm/2mm.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const NI, NJ, NK, NL = polybench_dataset((16, 18, 22, 24), (40, 50, 70, 80), (180, 190, 210, 220),
    (800, 900, 1100, 1200), (1600, 1800, 2200, 2400))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(ni, nj, nk, nl, A, B, C, D)
    @inbounds for i in 0:ni-1, j in 0:nk-1
        A[j+1, i+1] = DATA_TYPE(i * j % ni) / ni
    end
    @inbounds for i in 0:nk-1, j in 0:nj-1
        B[j+1, i+1] = DATA_TYPE(i * (j + 1) % nj) / nj
    end
    @inbounds for i in 0:nj-1, j in 0:nl-1
        C[j+1, i+1] = DATA_TYPE(i * (j + 3) % nl) / nl
    end
    @inbounds for i in 0:ni-1, j in 0:nl-1
        D[j+1, i+1] = DATA_TYPE(i * (j + 2) % nk) / nk
    end
    return DATA_TYPE(1.5), DATA_TYPE(1.2)
end

function print_array(ni, nl, D)
    polybench_dump_start()
    polybench_dump_begin("D")
    for i in 0:ni-1, j in 0:nl-1
        (i * ni + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(D[j+1, i+1])
    end
    polybench_dump_end("D")
    polybench_dump_finish()
end

function kernel_2mm(ni, nj, nk, nl, alpha, beta, tmp, A, B, C, D)
    @pragma "omp parallel for" for i in 1:ni
        @inbounds for j in 1:nj
            tmp[j, i] = DATA_TYPE(0.0)
            for k in 1:nk
                tmp[j, i] += alpha * A[k, i] * B[j, k]
            end
        end
    end
    @pragma "omp parallel for" for i in 1:ni
        @inbounds for j in 1:nl
            D[j, i] *= beta
            for k in 1:nj
                D[j, i] += tmp[k, i] * C[j, k]
            end
        end
    end
end

function main(args::Vector{String})
    ni, nj, nk, nl = NI, NJ, NK, NL
    tmp = Array{DATA_TYPE}(undef, nj, ni)
    A = Array{DATA_TYPE}(undef, nk, ni)
    B = Array{DATA_TYPE}(undef, nj, nk)
    C = Array{DATA_TYPE}(undef, nl, nj)
    D = Array{DATA_TYPE}(undef, nl, ni)
    alpha, beta = init_array(ni, nj, nk, nl, A, B, C, D)
    polybench_timed(kernel_2mm, ni, nj, nk, nl, alpha, beta, tmp, A, B, C, D)
    POLYBENCH_DUMP_ARRAYS && print_array(ni, nl, D)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
