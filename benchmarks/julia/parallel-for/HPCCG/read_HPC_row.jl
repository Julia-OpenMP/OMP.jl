# parallel-for HPCCG: port of parallel-for/HPCCG/read_HPC_row.cpp (BSD-3-Clause)

function read_HPC_row(data_file::String)
    @printf("Reading matrix info from %s...\n", data_file)

    if !isfile(data_file)
        @printf("Error: Cannot open file: %s\n", data_file)
        exit(1)
    end
    # fscanf of whitespace-separated "%d"/"%lld"/"%lf" fields
    in_file = Iterators.Stateful(eachsplit(read(data_file, String)))
    scan(::Type{T}) where {T} = parse(T, popfirst!(in_file))

    total_nrow = Int(scan(Int32))
    total_nnz = scan(Int64)

    local_nrow = total_nrow
    start_row = 0
    stop_row = local_nrow - 1

    nnz_in_row = Vector{Int32}(undef, local_nrow)
    ptr_to_vals_in_row = Vector{Int}(undef, local_nrow)
    ptr_to_inds_in_row = Vector{Int}(undef, local_nrow)
    ptr_to_diags = Vector{Int}(undef, local_nrow)

    x = Vector{Float64}(undef, local_nrow)
    b = Vector{Float64}(undef, local_nrow)
    xexact = Vector{Float64}(undef, local_nrow)

    local_nnz = 0
    for i in 1:total_nrow
        l = scan(Int32)
        local_nnz += l
        nnz_in_row[i] = l
    end

    list_of_vals = Vector{Float64}(undef, local_nnz)
    list_of_inds = Vector{Int32}(undef, local_nnz)

    ptr_to_vals_in_row[1] = 0
    ptr_to_inds_in_row[1] = 0
    for i in 2:local_nrow
        ptr_to_vals_in_row[i] = ptr_to_vals_in_row[i-1] + nnz_in_row[i-1]
        ptr_to_inds_in_row[i] = ptr_to_inds_in_row[i-1] + nnz_in_row[i-1]
    end

    for i in 1:total_nrow
        cur_nnz = scan(Int32)
        for j in 1:cur_nnz
            v = scan(Float64)
            l = scan(Int32)
            list_of_vals[ptr_to_vals_in_row[i]+j] = v
            list_of_inds[ptr_to_inds_in_row[i]+j] = l + 1
        end
    end

    for i in 1:total_nrow
        x[i] = scan(Float64)
        b[i] = scan(Float64)
        xexact[i] = scan(Float64)
    end

    A = HPC_Sparse_Matrix(start_row, stop_row, total_nrow, total_nnz, local_nrow, local_nrow, local_nnz,
                          nnz_in_row, ptr_to_vals_in_row, ptr_to_inds_in_row, ptr_to_diags,
                          list_of_vals, list_of_inds)
    return A, x, b, xexact
end
