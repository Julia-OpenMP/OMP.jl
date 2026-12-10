# parallel-for HPCCG: port of parallel-for/HPCCG/HPC_sparsemv.cpp (BSD-3-Clause)

function HPC_sparsemv(A::HPC_Sparse_Matrix, x::Vector{Float64}, y::Vector{Float64})
    nrow = A.local_nrow

    @pragma "omp parallel for" for i in 1:nrow
        @inbounds begin
            sum = 0.0
            cur_vals = A.ptr_to_vals_in_row[i]
            cur_inds = A.ptr_to_inds_in_row[i]
            cur_nnz = A.nnz_in_row[i]

            for j in 1:cur_nnz
                sum += A.list_of_vals[cur_vals+j] * x[A.list_of_inds[cur_inds+j]]
            end
            y[i] = sum
        end
    end
    return 0
end
