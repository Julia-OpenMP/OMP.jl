# PolyBench 3mm: port of parallel-for/polybench/polybench-code/linear-algebra/kernels/3mm/3mm.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "..", "utilities", "polybench.jl"))

const NI, NJ, NK, NL, NM = polybench_dataset((16, 18, 20, 22, 24), (40, 50, 60, 70, 80), (180, 190, 200, 210, 220),
    (800, 900, 1000, 1100, 1200), (1600, 1800, 2000, 2200, 2400))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(ni, nj, nk, nl, nm, A, B, C, D)
    @inbounds for i in 0:ni-1, j in 0:nk-1
        A[j+1, i+1] = DATA_TYPE(i * j % ni) / (5 * ni)
    end
    @inbounds for i in 0:nk-1, j in 0:nj-1
        B[j+1, i+1] = DATA_TYPE(i * (j + 1) % nj) / (5 * nj)
    end
    @inbounds for i in 0:nj-1, j in 0:nm-1
        C[j+1, i+1] = DATA_TYPE(i * (j + 3) % nl) / (5 * nl)
    end
    @inbounds for i in 0:nm-1, j in 0:nl-1
        D[j+1, i+1] = DATA_TYPE(i * (j + 2) % nk) / (5 * nk)
    end
end

function print_array(ni, nl, G)
    polybench_dump_start()
    polybench_dump_begin("G")
    for i in 0:ni-1, j in 0:nl-1
        (i * ni + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(G[j+1, i+1])
    end
    polybench_dump_end("G")
    polybench_dump_finish()
end

function kernel_3mm(ni, nj, nk, nl, nm, E, A, B, F, C, D, G)
    @pragma "omp parallel for" for i in 1:ni
        @inbounds for j in 1:nj
            E[j, i] = DATA_TYPE(0.0)
            for k in 1:nk
                E[j, i] += A[k, i] * B[j, k]
            end
        end
    end
    @pragma "omp parallel for" for i in 1:nj
        @inbounds for j in 1:nl
            F[j, i] = DATA_TYPE(0.0)
            for k in 1:nm
                F[j, i] += C[k, i] * D[j, k]
            end
        end
    end
    @pragma "omp parallel for" for i in 1:ni
        @inbounds for j in 1:nl
            G[j, i] = DATA_TYPE(0.0)
            for k in 1:nj
                G[j, i] += E[k, i] * F[j, k]
            end
        end
    end
end

function main(args::Vector{String})
    ni, nj, nk, nl, nm = NI, NJ, NK, NL, NM
    E = Array{DATA_TYPE}(undef, nj, ni)
    A = Array{DATA_TYPE}(undef, nk, ni)
    B = Array{DATA_TYPE}(undef, nj, nk)
    F = Array{DATA_TYPE}(undef, nl, nj)
    C = Array{DATA_TYPE}(undef, nm, nj)
    D = Array{DATA_TYPE}(undef, nl, nm)
    G = Array{DATA_TYPE}(undef, nl, ni)
    init_array(ni, nj, nk, nl, nm, A, B, C, D)
    polybench_timed(kernel_3mm, ni, nj, nk, nl, nm, E, A, B, F, C, D, G)
    POLYBENCH_DUMP_ARRAYS && print_array(ni, nl, G)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
