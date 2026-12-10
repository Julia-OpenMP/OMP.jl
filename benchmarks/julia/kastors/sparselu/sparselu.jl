# KASTORS sparselu: port of kastors/sparselu/src/sparselu.c and kastors/sparselu/include/sparselu.h (GPL-2.0-or-later)
# C `float **BENCH` is a Vector{Vector{Float32}} of matrix_size^2 row-major blocks; its unassigned
# cells are the C NULL blocks. The including script defines `_OPENMP` (and `sparselu_par_call`).
include(joinpath(@__DIR__, "..", "common", "main.jl"))
include(joinpath(@__DIR__, "sparselu-seq.jl"))

const EPSILON = 1.0e-6

# Block (ii, jj) of `genmat`, initialized from `init_val`; returns the next `init_val`.
function genblock(M::Vector{Vector{Float32}}, ii::Int, jj::Int, init_val::Int, matrix_size::Int,
                  submatrix_size::Int)::Int
    null_entry = false
    if ii < jj && ii % 3 != 0
        null_entry = true
    end
    if ii > jj && jj % 3 != 0
        null_entry = true
    end
    if ii % 2 == 1
        null_entry = true
    end
    if jj % 2 == 1
        null_entry = true
    end
    if ii == jj
        null_entry = false
    end
    if ii == jj - 1
        null_entry = false
    end
    if ii - 1 == jj
        null_entry = false
    end
    if !null_entry
        p = Vector{Float32}(undef, submatrix_size * submatrix_size)
        M[ii*matrix_size+jj+1] = p
        @inbounds for k in eachindex(p)
            init_val = (3125 * init_val) % 65536
            p[k] = Float32((init_val - 32768.0) / 16384.0)
        end
    end
    return init_val
end

function genmat(M::Vector{Vector{Float32}}, matrix_size::Int, submatrix_size::Int)
    init_val = 1325
    for ii in 0:matrix_size-1, jj in 0:matrix_size-1
        @static if _OPENMP
            # init_val is firstprivate (implicitly in C): every block restarts from 1325
            @pragma "omp task shared(M)" begin
                genblock(M, ii, jj, init_val, matrix_size, submatrix_size)
            end
        else
            init_val = genblock(M, ii, jj, init_val, matrix_size, submatrix_size)
        end
    end
    @static if _OPENMP
        @pragma "omp taskwait"
    end
end

allocate_clean_block(submatrix_size::Int) = zeros(Float32, submatrix_size * submatrix_size)

function lu0(diag::Vector{Float32}, submatrix_size::Int)
    s = submatrix_size
    @inbounds for k in 0:s-1, i in k+1:s-1
        diag[i*s+k+1] = diag[i*s+k+1] / diag[k*s+k+1]
        for j in k+1:s-1
            diag[i*s+j+1] = diag[i*s+j+1] - diag[i*s+k+1] * diag[k*s+j+1]
        end
    end
end

function bdiv(diag::Vector{Float32}, row::Vector{Float32}, submatrix_size::Int)
    s = submatrix_size
    @inbounds for i in 0:s-1, k in 0:s-1
        row[i*s+k+1] = row[i*s+k+1] / diag[k*s+k+1]
        for j in k+1:s-1
            row[i*s+j+1] = row[i*s+j+1] - row[i*s+k+1] * diag[k*s+j+1]
        end
    end
end

function bmod(row::Vector{Float32}, col::Vector{Float32}, inner::Vector{Float32}, submatrix_size::Int)
    s = submatrix_size
    @inbounds for i in 0:s-1, j in 0:s-1, k in 0:s-1
        inner[i*s+j+1] = inner[i*s+j+1] - row[i*s+k+1] * col[k*s+j+1]
    end
end

function fwd(diag::Vector{Float32}, col::Vector{Float32}, submatrix_size::Int)
    s = submatrix_size
    @inbounds for j in 0:s-1, k in 0:s-1, i in k+1:s-1
        col[i*s+j+1] = col[i*s+j+1] - diag[i*s+k+1] * col[k*s+j+1]
    end
end

function sparselu_init(matrix_size::Int, submatrix_size::Int)
    BENCH = Vector{Vector{Float32}}(undef, matrix_size * matrix_size)
    genmat(BENCH, matrix_size, submatrix_size)
    return BENCH
end

function checkmat(M::Vector{Float32}, N::Vector{Float32}, submatrix_size::Int)::Int
    s = submatrix_size
    for i in 0:s-1, j in 0:s-1
        r_err = M[i*s+j+1] - N[i*s+j+1]
        r_err == 0.0 && continue
        if r_err < 0.0
            r_err = -r_err
        end
        M[i*s+j+1] == 0 && return 0
        r_err = r_err / M[i*s+j+1]
        r_err > EPSILON && return 0
    end
    return 1
end

function sparselu_check(BENCH_SEQ::Vector{Vector{Float32}}, BENCH::Vector{Vector{Float32}}, matrix_size::Int,
                        submatrix_size::Int)::Int
    ok = 1
    ii = 0
    while ii < matrix_size && ok != 0
        jj = 0
        while jj < matrix_size && ok != 0
            k = ii * matrix_size + jj + 1
            seq, par = isassigned(BENCH_SEQ, k), isassigned(BENCH, k)
            if !seq && par
                ok = 0
            end
            if seq && !par
                ok = 0
            end
            if seq && par
                ok = checkmat(BENCH_SEQ[k], BENCH[k], submatrix_size)
            end
            jj += 1
        end
        ii += 1
    end
    return ok
end

function run(params::UserParameters)::Float64
    matrix_size = params.matrix_size
    if matrix_size <= 0
        matrix_size = 64
        params.matrix_size = matrix_size
    end
    submatrix_size = params.submatrix_size
    if submatrix_size <= 0
        submatrix_size = 64
        params.submatrix_size = submatrix_size
    end

    local BENCH::Vector{Vector{Float32}}
    @static if _OPENMP
        @pragma "omp parallel" begin
            @pragma "omp masked" begin
                BENCH = sparselu_init(matrix_size, submatrix_size)
            end
        end
    else
        BENCH = sparselu_init(matrix_size, submatrix_size)
    end

    start = time_ns()
    @static if _OPENMP
        sparselu_par_call(BENCH, matrix_size, submatrix_size)
    else
        sparselu_seq_call(BENCH, matrix_size, submatrix_size)
    end
    wtime = (time_ns() - start) / 1e9

    @static if _OPENMP
        if params.check
            BENCH_SEQ = sparselu_init(matrix_size, submatrix_size)
            sparselu_seq_call(BENCH_SEQ, matrix_size, submatrix_size)
            params.succeed = sparselu_check(BENCH_SEQ, BENCH, matrix_size, submatrix_size)
        end
    else
        params.succeed = 1
    end
    return wtime
end
