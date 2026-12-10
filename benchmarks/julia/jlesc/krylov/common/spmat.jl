# jlesc krylov: port of jlesc/openmp/krylov/common/spmat.{h,cpp} (NOASSERTION)
using Printf

const SPMAT_STENCIL_7PT = 7
const SPMAT_STENCIL_27PT = 27

"Square CSR matrix with 1-based `row_ptr`/`col_idx` (columns unsorted within a row)."
struct SpMatrix
    n::Int
    nnz::Int
    row_ptr::Vector{Int32}
    col_idx::Vector{Int32}
    val::Vector{Float64}
end

"SPD 3-D 7/27-point stencil matrix on an `nx*ny*nz` grid -> `(A, b, xexact)`, `b = A*1`."
function spmat_generate_stencil(nx::Int, ny::Int, nz::Int, stencil::Int)
    n = nx * ny * nz
    use7 = stencil == SPMAT_STENCIL_7PT
    diag_val = Float64(stencil)
    max_nnz = stencil * n
    row_ptr = Vector{Int32}(undef, n + 1)
    col_idx = Vector{Int32}(undef, max_nnz)
    val = Vector{Float64}(undef, max_nnz)
    b = Vector{Float64}(undef, n)
    xexact = Vector{Float64}(undef, n)

    k = 0
    row_ptr[1] = 1
    for iz in 0:nz-1, iy in 0:ny-1, ix in 0:nx-1
        row = (iz * ny + iy) * nx + ix
        noffdiag = 0
        for sz in -1:1
            jz = iz + sz
            (jz < 0 || jz >= nz) && continue
            for sy in -1:1
                jy = iy + sy
                (jy < 0 || jy >= ny) && continue
                for sx in -1:1
                    jx = ix + sx
                    (jx < 0 || jx >= nx) && continue
                    use7 && sx * sx + sy * sy + sz * sz > 1 && continue
                    col = (jz * ny + jy) * nx + jx
                    k += 1
                    col_idx[k] = col + 1
                    if col == row
                        val[k] = diag_val
                    else
                        val[k] = -1.0
                        noffdiag += 1
                    end
                end
            end
        end
        row_ptr[row+2] = k + 1
        b[row+1] = diag_val - noffdiag
        xexact[row+1] = 1.0
    end
    # trimmed to nnz, so that mapping the whole arrays maps C's col_idx[0:nnz], val[0:nnz]
    resize!(col_idx, k)
    resize!(val, k)
    return SpMatrix(n, k, row_ptr, col_idx, val), b, xexact
end

"Nonsymmetric 7-point convection-diffusion matrix -> `(A, b, xexact)`, `b = A*1`."
function spmat_generate_convdiff(nx::Int, ny::Int, nz::Int, conv::Float64)
    n = nx * ny * nz
    diag_val = 7.0
    half = 0.5 * conv
    max_nnz = 7 * n
    off = ((-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1))
    coef = (-1.0 - half, -1.0 + half, -1.0 - half, -1.0 + half, -1.0 - half, -1.0 + half)

    row_ptr = Vector{Int32}(undef, n + 1)
    col_idx = Vector{Int32}(undef, max_nnz)
    val = Vector{Float64}(undef, max_nnz)
    b = Vector{Float64}(undef, n)
    xexact = Vector{Float64}(undef, n)

    k = 0
    row_ptr[1] = 1
    for iz in 0:nz-1, iy in 0:ny-1, ix in 0:nx-1
        row = (iz * ny + iy) * nx + ix
        rowsum = 0.0
        for m in 1:6
            jx = ix + off[m][1]
            jy = iy + off[m][2]
            jz = iz + off[m][3]
            (jx < 0 || jx >= nx || jy < 0 || jy >= ny || jz < 0 || jz >= nz) && continue
            k += 1
            col_idx[k] = (jz * ny + jy) * nx + jx + 1
            val[k] = coef[m]
            rowsum += coef[m]
        end
        k += 1
        col_idx[k] = row + 1
        val[k] = diag_val
        rowsum += diag_val
        row_ptr[row+2] = k + 1
        b[row+1] = rowsum
        xexact[row+1] = 1.0
    end
    resize!(col_idx, k)
    resize!(val, k)
    return SpMatrix(n, k, row_ptr, col_idx, val), b, xexact
end

function mm_fatal(path::AbstractString, msg::AbstractString)
    println(stderr, "spmat: Matrix Market load '", path, "': ", msg)
    exit(1)
end

mm_ieq(a::AbstractString, b::AbstractString) = lowercase(a) == lowercase(b)

"Next line that is neither a comment nor blank, or `nothing` at end of file."
function mm_next_data_line(f::IO)
    while !eof(f)
        line = readline(f)
        p = lstrip(line, (' ', '\t'))
        (isempty(p) || p[1] == '%' || p[1] == '\r') && continue
        return line
    end
    return nothing
end

"Leading whitespace-separated fields of `line` parsed as `T`s, up to the first failure (sscanf)."
function mm_scan(::Type{T}, line::AbstractString, max::Int) where {T}
    out = T[]
    for tok in Iterators.take(eachsplit(line), max)
        v = tryparse(T, tok)
        v === nothing && break
        push!(out, v)
    end
    return out
end

"Imports a square coordinate Matrix Market file -> `(A, b, xexact)`, `b = A*1`; exits on error."
function spmat_load_matrixmarket(path::AbstractString)
    f = try
        open(path, "r")
    catch
        mm_fatal(path, "cannot open file")
    end

    eof(f) && mm_fatal(path, "empty file (no header)")
    hdr = split(readline(f))
    (length(hdr) < 5 || !mm_ieq(hdr[1], "%%MatrixMarket")) && mm_fatal(path, "not a MatrixMarket file (bad banner)")
    _, obj, fmt, field, sym = hdr
    mm_ieq(obj, "matrix") || mm_fatal(path, "object is not 'matrix'")
    mm_ieq(fmt, "coordinate") || mm_fatal(path, "unsupported format (expected 'coordinate'; 'array'/dense not supported)")

    is_pattern = mm_ieq(field, "pattern")
    is_integer = mm_ieq(field, "integer")
    (is_pattern || is_integer || mm_ieq(field, "real")) ||
        mm_fatal(path, "unsupported field (expected real/integer/pattern; complex not supported)")

    is_sym = mm_ieq(sym, "symmetric")
    is_skew = mm_ieq(sym, "skew-symmetric")
    is_gen = mm_ieq(sym, "general")
    (is_sym || is_skew || is_gen) ||
        mm_fatal(path, "unsupported symmetry (expected general/symmetric/skew-symmetric; hermitian not supported)")
    mirror = is_sym || is_skew

    line = mm_next_data_line(f)
    line === nothing && mm_fatal(path, "missing size line")
    dims = mm_scan(Int, line, 3)
    length(dims) == 3 || mm_fatal(path, "malformed size line")
    nr, nc, snnz = dims
    nr != nc && mm_fatal(path, "matrix is not square")
    (nr <= 0 || snnz < 0) && mm_fatal(path, "invalid dimensions")
    n = nr

    Ti = Vector{Int}(undef, snnz)
    Tj = Vector{Int}(undef, snnz)
    Tv = Vector{Float64}(undef, snnz)
    ndiag = 0
    for e in 1:snnz
        line = mm_next_data_line(f)
        line === nothing && mm_fatal(path, "truncated file (fewer entries than declared in the size line)")
        ij = mm_scan(Int, line, 2)
        length(ij) < 2 && mm_fatal(path, "malformed entry line")
        v = 1.0
        if !is_pattern
            vs = mm_scan(Float64, line, 3)
            length(vs) < 3 && mm_fatal(path, "malformed entry line")
            v = vs[3]
        end
        i, j = ij
        (i < 1 || i > nr || j < 1 || j > nc) && mm_fatal(path, "entry index out of range")
        Ti[e], Tj[e], Tv[e] = i, j, v
        i == j && (ndiag += 1)
    end
    close(f)

    full = mirror ? 2 * snnz - ndiag : snnz
    full > typemax(Int32) && mm_fatal(path, "too many nonzeros for 32-bit indexing (idx_t)")

    row_ptr = zeros(Int32, n + 1)
    col_idx = Vector{Int32}(undef, full)
    val = Vector{Float64}(undef, full)
    for e in 1:snnz
        row_ptr[Ti[e]+1] += 1
        mirror && Ti[e] != Tj[e] && (row_ptr[Tj[e]+1] += 1)
    end
    row_ptr[1] = 1
    for i in 1:n
        row_ptr[i+1] += row_ptr[i]
    end

    cur = row_ptr[1:n]
    for e in 1:snnz
        i, j, v = Ti[e], Tj[e], Tv[e]
        p = cur[i]
        cur[i] += 1
        col_idx[p] = j
        val[p] = v
        if mirror && i != j
            q = cur[j]
            cur[j] += 1
            col_idx[q] = i
            val[q] = is_skew ? -v : v
        end
    end

    b = Vector{Float64}(undef, n)
    xexact = Vector{Float64}(undef, n)
    nzero_diag = 0
    for i in 1:n
        rowsum, diag = 0.0, 0.0
        for k in row_ptr[i]:row_ptr[i+1]-1
            rowsum += val[k]
            col_idx[k] == i && (diag = val[k])
        end
        b[i] = rowsum
        xexact[i] = 1.0
        diag == 0.0 && (nzero_diag += 1)
    end

    println("Matrix Market import: ", path)
    @printf("  format      : coordinate %s %s\n", is_pattern ? "pattern" : is_integer ? "integer" : "real",
            is_gen ? "general" : is_skew ? "skew-symmetric" : "symmetric")
    @printf("  nrows       : %d\n", nr)
    @printf("  ncols       : %d\n", nc)
    @printf("  stored nnz  : %d\n", snnz)
    @printf("  full nnz    : %d%s\n", full, mirror ? "   (triangle expanded)" : "")
    @printf("  nnz/row avg : %.1f\n", n != 0 ? full / n : 0.0)
    nzero_diag != 0 &&
        @printf("  WARNING     : %d row(s) have a zero diagonal (Jacobi preconditioner will divide by zero)\n", nzero_diag)
    return SpMatrix(n, full, row_ptr, col_idx, val), b, xexact
end

"y = A*x (serial reference SpMV)."
function spmat_spmv(A::SpMatrix, x::Vector{Float64}, y::Vector{Float64})
    row_ptr, col_idx, val = A.row_ptr, A.col_idx, A.val
    @inbounds for i in 1:A.n
        s = 0.0
        for k in row_ptr[i]:row_ptr[i+1]-1
            s += val[k] * x[col_idx[k]]
        end
        y[i] = s
    end
end

"diag[i] = A[i, i]."
function spmat_extract_diagonal(A::SpMatrix, diag::Vector{Float64})
    for i in 1:A.n
        diag[i] = 0.0
        for k in A.row_ptr[i]:A.row_ptr[i+1]-1
            if A.col_idx[k] == i
                diag[i] = A.val[k]
                break
            end
        end
    end
end

"A[i, i] -= sigma."
function spmat_shift_diagonal(A::SpMatrix, sigma::Float64)
    for i in 1:A.n
        for k in A.row_ptr[i]:A.row_ptr[i+1]-1
            if A.col_idx[k] == i
                A.val[k] -= sigma
                break
            end
        end
    end
end
