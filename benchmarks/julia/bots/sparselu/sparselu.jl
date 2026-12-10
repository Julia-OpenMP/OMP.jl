# BOTS sparselu: code shared by sparselu_for.jl and sparselu_single.jl, port of
# bots/omp-tasks/sparselu/sparselu_{for,single}/{sparselu.c,sparselu.h,app-desc.h} (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :none || error("sparselu has no cut-off versions: unset BOTS_CUTOFF (got $BOTS_CUTOFF)")

const EPSILON = 1.0e-6

# C `float **M`: M[ii*bots_arg_size+jj+1] is block (ii, jj), `nothing` for NULL; blocks are
# row-major bots_arg_size_1^2 floats.
const Block = Vector{Float32}
const BlockMatrix = Vector{Union{Nothing,Block}}

function checkmat(M::Block, N::Block)
    bs = bots_arg_size_1
    for i in 0:bs-1, j in 0:bs-1
        r_err = M[i*bs+j+1] - N[i*bs+j+1]
        r_err == 0.0 && continue
        r_err < 0.0 && (r_err = -r_err)
        if M[i*bs+j+1] == 0
            @bots_message("Checking failure: A[%d][%d]=%f  B[%d][%d]=%f; \n", i, j, M[i*bs+j+1], i, j, N[i*bs+j+1])
            return false
        end
        r_err = r_err / M[i*bs+j+1]
        if r_err > EPSILON
            @bots_message("Checking failure: A[%d][%d]=%f  B[%d][%d]=%f; Relative Error=%f\n",
                          i, j, M[i*bs+j+1], i, j, N[i*bs+j+1], r_err)
            return false
        end
    end
    return true
end

function genmat(M::BlockMatrix)
    n, bs = bots_arg_size, bots_arg_size_1
    init_val = 1325
    for ii in 0:n-1, jj in 0:n-1
        null_entry = false
        (ii < jj) && (ii % 3 != 0) && (null_entry = true)
        (ii > jj) && (jj % 3 != 0) && (null_entry = true)
        ii % 2 == 1 && (null_entry = true)
        jj % 2 == 1 && (null_entry = true)
        ii == jj && (null_entry = false)
        ii == jj - 1 && (null_entry = false)
        ii - 1 == jj && (null_entry = false)
        if !null_entry
            p = Block(undef, bs * bs)
            for k in 1:bs*bs
                init_val = (3125 * init_val) % 65536
                p[k] = Float32((init_val - 32768.0) / 16384.0)
            end
            M[ii*n+jj+1] = p
        else
            M[ii*n+jj+1] = nothing
        end
    end
end

function print_structure(name::String, M::BlockMatrix)
    n = bots_arg_size
    @bots_message("Structure for matrix %s @ 0x%p\n", name, pointer(M))
    for ii in 0:n-1
        for jj in 0:n-1
            if M[ii*n+jj+1] !== nothing
                @bots_message("x")
            else
                @bots_message(" ")
            end
        end
        @bots_message("\n")
    end
    @bots_message("\n")
end

allocate_clean_block() = zeros(Float32, bots_arg_size_1 * bots_arg_size_1)

function lu0(diag::Block)
    bs = bots_arg_size_1
    @inbounds for k in 0:bs-1, i in k+1:bs-1
        diag[i*bs+k+1] = diag[i*bs+k+1] / diag[k*bs+k+1]
        for j in k+1:bs-1
            diag[i*bs+j+1] = diag[i*bs+j+1] - diag[i*bs+k+1] * diag[k*bs+j+1]
        end
    end
end

function bdiv(diag::Block, row::Block)
    bs = bots_arg_size_1
    @inbounds for i in 0:bs-1, k in 0:bs-1
        row[i*bs+k+1] = row[i*bs+k+1] / diag[k*bs+k+1]
        for j in k+1:bs-1
            row[i*bs+j+1] = row[i*bs+j+1] - row[i*bs+k+1] * diag[k*bs+j+1]
        end
    end
end

function bmod(row::Block, col::Block, inner::Block)
    bs = bots_arg_size_1
    @inbounds for i in 0:bs-1, j in 0:bs-1, k in 0:bs-1
        inner[i*bs+j+1] = inner[i*bs+j+1] - row[i*bs+k+1] * col[k*bs+j+1]
    end
end

function fwd(diag::Block, col::Block)
    bs = bots_arg_size_1
    @inbounds for j in 0:bs-1, k in 0:bs-1, i in k+1:bs-1
        col[i*bs+j+1] = col[i*bs+j+1] - diag[i*bs+k+1] * col[k*bs+j+1]
    end
end

function sparselu_init(pass::String)
    M = BlockMatrix(undef, bots_arg_size * bots_arg_size)
    genmat(M)
    print_structure(pass, M)
    return M
end

function sparselu_seq_call(BENCH::BlockMatrix)
    n = bots_arg_size
    for kk in 0:n-1
        lu0(BENCH[kk*n+kk+1]::Block)
        for jj in kk+1:n-1
            if BENCH[kk*n+jj+1] !== nothing
                fwd(BENCH[kk*n+kk+1]::Block, BENCH[kk*n+jj+1]::Block)
            end
        end
        for ii in kk+1:n-1
            if BENCH[ii*n+kk+1] !== nothing
                bdiv(BENCH[kk*n+kk+1]::Block, BENCH[ii*n+kk+1]::Block)
            end
        end
        for ii in kk+1:n-1
            if BENCH[ii*n+kk+1] !== nothing
                for jj in kk+1:n-1
                    if BENCH[kk*n+jj+1] !== nothing
                        BENCH[ii*n+jj+1] === nothing && (BENCH[ii*n+jj+1] = allocate_clean_block())
                        bmod(BENCH[ii*n+kk+1]::Block, BENCH[kk*n+jj+1]::Block, BENCH[ii*n+jj+1]::Block)
                    end
                end
            end
        end
    end
end

sparselu_fini(BENCH::BlockMatrix, pass::String) = print_structure(pass, BENCH)

function sparselu_check(SEQ::BlockMatrix, BENCH::BlockMatrix)
    n = bots_arg_size
    ok = true
    ii = 0
    while ii < n && ok
        jj = 0
        while jj < n && ok
            s, b = SEQ[ii*n+jj+1], BENCH[ii*n+jj+1]
            s === nothing && b !== nothing && (ok = false)
            s !== nothing && b === nothing && (ok = false)
            s !== nothing && b !== nothing && (ok = checkmat(s, b))
            jj += 1
        end
        ii += 1
    end
    return ok ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL
end

global SEQ::BlockMatrix = BlockMatrix()
global BENCH::BlockMatrix = BlockMatrix()

# bots_main keywords of app-desc.h but the name and kernel
const SPARSELU_APP = (
    parameters = () -> @sprintf("S1=%dx%d, S2=%dx%d", bots_arg_size, bots_arg_size, bots_arg_size_1, bots_arg_size_1),
    arg_size = (50, "Matrix Size"),
    arg_size_1 = (100, "Submatrix Size"),
    kernel_init = () -> (global BENCH = sparselu_init("benchmark"); nothing),
    kernel_fini = () -> sparselu_fini(BENCH, "benchmark"),
    seq_init = () -> (global SEQ = sparselu_init("serial"); nothing),
    kernel_seq = () -> sparselu_seq_call(SEQ),
    seq_fini = () -> sparselu_fini(SEQ, "serial"),
    check_uses_seq_result = true,
    check = () -> sparselu_check(SEQ, BENCH))
