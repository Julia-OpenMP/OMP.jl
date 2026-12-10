# parallel-for HPCCG: port of parallel-for/HPCCG/HPC_Sparse_Matrix.hpp (BSD-3-Clause)

# The C pointers into list_of_vals/list_of_inds are 0-based offsets (`*p` is `list[p+1]`);
# column indices are 1-based.
struct HPC_Sparse_Matrix
    start_row::Int
    stop_row::Int
    total_nrow::Int
    total_nnz::Int64
    local_nrow::Int
    local_ncol::Int
    local_nnz::Int
    nnz_in_row::Vector{Int32}
    ptr_to_vals_in_row::Vector{Int}
    ptr_to_inds_in_row::Vector{Int}
    ptr_to_diags::Vector{Int}
    list_of_vals::Vector{Float64}
    list_of_inds::Vector{Int32}
end
