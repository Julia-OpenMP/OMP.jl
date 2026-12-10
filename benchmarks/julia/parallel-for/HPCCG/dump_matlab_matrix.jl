# parallel-for HPCCG: port of parallel-for/HPCCG/dump_matlab_matrix.cpp (BSD-3-Clause)

function dump_matlab_matrix(A::HPC_Sparse_Matrix, rank::Int)
    nrow = A.local_nrow
    start_row = nrow * rank

    0 <= rank <= 3 || return 0
    open("mat$rank.dat", "w") do handle
        for i in 1:nrow
            cur_vals = A.ptr_to_vals_in_row[i]
            cur_inds = A.ptr_to_inds_in_row[i]
            cur_nnz = A.nnz_in_row[i]
            for j in 1:cur_nnz
                @printf(handle, " %d %d %22.16e\n", start_row + i, A.list_of_inds[cur_inds+j], A.list_of_vals[cur_vals+j])
            end
        end
    end
    return 0
end
