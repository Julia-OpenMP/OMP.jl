# parallel-for HPCCG: port of parallel-for/HPCCG/generate_matrix.cpp (BSD-3-Clause)

function generate_matrix(nx::Int, ny::Int, nz::Int)
    size = 1
    rank = 0

    use_7pt_stencil = false

    local_nrow = nx * ny * nz
    @assert local_nrow > 0
    local_nnz = 27 * local_nrow

    total_nrow = local_nrow * size
    total_nnz = 27 * Int64(total_nrow)

    start_row = local_nrow * rank
    stop_row = start_row + local_nrow - 1

    nnz_in_row = Vector{Int32}(undef, local_nrow)
    ptr_to_vals_in_row = Vector{Int}(undef, local_nrow)
    ptr_to_inds_in_row = Vector{Int}(undef, local_nrow)
    ptr_to_diags = Vector{Int}(undef, local_nrow)

    x = Vector{Float64}(undef, local_nrow)
    b = Vector{Float64}(undef, local_nrow)
    xexact = Vector{Float64}(undef, local_nrow)

    list_of_vals = Vector{Float64}(undef, local_nnz)
    list_of_inds = Vector{Int32}(undef, local_nnz)

    curvalptr = 0
    curindptr = 0

    nnzglobal = Int64(0)
    for iz in 0:nz-1, iy in 0:ny-1, ix in 0:nx-1
        curlocalrow = iz * nx * ny + iy * nx + ix + 1
        currow = start_row + iz * nx * ny + iy * nx + ix
        nnzrow = 0
        ptr_to_vals_in_row[curlocalrow] = curvalptr
        ptr_to_inds_in_row[curlocalrow] = curindptr
        for sz in -1:1, sy in -1:1, sx in -1:1
            curcol = currow + sz * nx * ny + sy * nx + sx
            if (ix + sx >= 0) && (ix + sx < nx) && (iy + sy >= 0) && (iy + sy < ny) && (curcol >= 0 && curcol < total_nrow)
                if !use_7pt_stencil || (sz * sz + sy * sy + sx * sx <= 1)
                    if curcol == currow
                        ptr_to_diags[curlocalrow] = curvalptr
                        list_of_vals[curvalptr += 1] = 27.0
                    else
                        list_of_vals[curvalptr += 1] = -1.0
                    end
                    list_of_inds[curindptr += 1] = curcol + 1
                    nnzrow += 1
                end
            end
        end
        nnz_in_row[curlocalrow] = nnzrow
        nnzglobal += nnzrow
        x[curlocalrow] = 0.0
        b[curlocalrow] = 27.0 - Float64(nnzrow - 1)
        xexact[curlocalrow] = 1.0
    end

    A = HPC_Sparse_Matrix(start_row, stop_row, total_nrow, total_nnz, local_nrow, local_nrow, local_nnz,
                          nnz_in_row, ptr_to_vals_in_row, ptr_to_inds_in_row, ptr_to_diags,
                          list_of_vals, list_of_inds)
    return A, x, b, xexact
end
