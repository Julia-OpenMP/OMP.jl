# PolyBench nussinov: port of parallel-for/polybench/polybench-code/medley/nussinov/nussinov.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const N = polybench_dataset(60, 180, 500, 2500, 5500)
const DATA_TYPE = polybench_data_type(:INT)

const base = Cchar  # RNA bases, in [0, 3]

match(b1, b2) = b1 + b2 == 3 ? Cint(1) : Cint(0)
max_score(s1, s2) = s1 >= s2 ? s1 : s2

function init_array(n, seq, table)
    @inbounds for i in 0:n-1
        seq[i+1] = base((i + 1) % 4)
    end
    @inbounds for i in 0:n-1, j in 0:n-1
        table[j+1, i+1] = 0
    end
end

function print_array(n, table)
    t = 0
    polybench_dump_start()
    polybench_dump_begin("table")
    for i in 0:n-1, j in i:n-1
        t % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(table[j+1, i+1])
        t += 1
    end
    polybench_dump_end("table")
    polybench_dump_finish()
end

# i and j carry dependences (table[i][j-1], table[i][k], table[i+1][j]): only the k reduction is parallel
function kernel_nussinov(n, seq, table)
    for i in n:-1:1
        @inbounds for j in i+1:n
            if j - 1 >= 1
                table[j, i] = max_score(table[j, i], table[j-1, i])
            end
            if i + 1 <= n
                table[j, i] = max_score(table[j, i], table[j, i+1])
            end
            if j - 1 >= 1 && i + 1 <= n
                if i < j - 1
                    table[j, i] = max_score(table[j, i], table[j-1, i+1] + match(seq[i], seq[j]))
                else
                    table[j, i] = max_score(table[j, i], table[j-1, i+1])
                end
            end
            tij = table[j, i]
            @pragma "omp parallel for reduction(max: tij)" for k in i+1:j-1
                @inbounds tij = max_score(tij, table[k, i] + table[j, k+1])
            end
            table[j, i] = tij
        end
    end
end

function main(args::Vector{String})
    n = N
    seq = Vector{base}(undef, n)
    table = Array{DATA_TYPE}(undef, n, n)
    init_array(n, seq, table)
    polybench_timed(kernel_nussinov, n, seq, table)
    POLYBENCH_DUMP_ARRAYS && print_array(n, table)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
