# jlesc llm.c: port of jlesc/openmp/llm.c/llmc/dataloader.h (MIT)
# The DataLoader (not the EvalLoader).

const HEADER_SIZE = 256

mutable struct DataLoader
    process_rank::Int
    num_processes::Int
    B::Int
    T::Int
    num_tokens::Int
    shard_num_samples::Int
    glob_result::Vector{String}
    current_shard_idx::Int
    current_sample_idx::Int
    tokens_file::Union{Nothing,IOStream}
    buffer::Vector{UInt16}
    inputs::Vector{Int32}
    targets::Vector{Int32}
    shuffle_rng::mt19937_state
    should_shuffle::Bool
    shard_indices::Vector{Int32}
    intra_shard_indices::Vector{Int32}
    total_batch_size_bytes::Int
    local_batch_offset_bytes::Int
    header_bytes::Int
    file_size_bytes::Int64
end

"libc `glob(pattern, 0, ...)` for wildcards (`*`, `?`, `[...]`) in the last path component."
function glob(pattern::AbstractString)
    dir, base = splitdir(pattern)
    occursin(r"[*?\[]", base) || return ispath(pattern) ? [pattern] : String[]
    rx = IOBuffer()
    for c in base
        print(rx, c == '*' ? ".*" : c == '?' ? "." : c in "[]" ? c : c in "\\^\$.|+(){}" ? "\\$c" : c)
    end
    re = Regex("^" * String(take!(rx)) * "\$")
    files = isdir(isempty(dir) ? "." : dir) ? readdir(isempty(dir) ? "." : dir) : String[]
    return [joinpath(dir, f) for f in sort(files) if !startswith(f, ".") && occursin(re, f)]
end

function dataloader_load_shard_(loader::DataLoader, shard_index::Int)::Int64
    if loader.should_shuffle
        shard_index = Int(loader.shard_indices[shard_index+1])
    end
    filename = loader.glob_result[shard_index+1]
    loader.tokens_file === nothing || @fcloseCheck(loader.tokens_file)
    tokens_file = @fopenCheck(filename, "rb")
    loader.tokens_file = tokens_file
    header = Vector{Int32}(undef, HEADER_SIZE)
    @freadCheck(header, tokens_file)
    if header[1] != 20240520
        print("Bad magic in the data file\n")
        print("---> HINT: Are you passing in a correct file?\n")
        print("---> HINT: The data encoding may have changed, re-run data prepro or refer again to README.\n")
        exit(1)
    end
    header[2] != 1 && (print("Bad version in data file\n"); exit(1))
    ntok = Int64(header[3])
    @assert ntok > 0
    @fseekCheck(tokens_file, 0, SEEK_END)
    loader.file_size_bytes = position(tokens_file)
    @fseekCheck(tokens_file, 0, SEEK_SET)
    expected_file_size = HEADER_SIZE * sizeof(Int32) + ntok * sizeof(UInt16)
    if loader.file_size_bytes != expected_file_size
        print("Error: file size is not as expected\n")
        exit(1)
    end
    # -1 uint16_t due to us taking B*T+1 tokens but moving by B*T tokens
    loader.shard_num_samples = (ntok * sizeof(UInt16) - sizeof(UInt16)) ÷ loader.total_batch_size_bytes
    return ntok
end

function prepare_intra_shard_indices_(loader::DataLoader)
    loader.intra_shard_indices = Vector{Int32}(undef, loader.shard_num_samples)
    init_identity_permutation(loader.intra_shard_indices, loader.shard_num_samples)
    random_permutation(loader.intra_shard_indices, loader.shard_num_samples, loader.shuffle_rng)
end

function dataloader_reset(loader::DataLoader)
    loader.current_shard_idx = 0
    loader.current_sample_idx = 0
    if loader.should_shuffle
        random_permutation(loader.shard_indices, length(loader.glob_result), loader.shuffle_rng)
    end
    dataloader_load_shard_(loader, loader.current_shard_idx)
    loader.should_shuffle && prepare_intra_shard_indices_(loader)
    return nothing
end

function dataloader_advance_(loader::DataLoader)
    if loader.current_shard_idx == length(loader.glob_result) - 1
        # if we are at the last shard, we reset the loader and start a new epoch
        dataloader_reset(loader)
        return
    end
    loader.current_shard_idx = (loader.current_shard_idx + 1) % length(loader.glob_result)
    loader.current_sample_idx = 0
    dataloader_load_shard_(loader, loader.current_shard_idx)
    loader.should_shuffle && prepare_intra_shard_indices_(loader)
    return nothing
end

function dataloader_init(filename_pattern::AbstractString, B::Int, T::Int, process_rank::Int,
                         num_processes::Int, should_shuffle::Bool)
    loader = DataLoader(process_rank, num_processes, B, T, 0, 0, String[], 0, 0, nothing,
        UInt16[], Int32[], Int32[], mt19937_state(), should_shuffle, Int32[], Int32[],
        num_processes * B * T * sizeof(UInt16), process_rank * B * T * sizeof(UInt16),
        HEADER_SIZE * sizeof(Int32), 0)

    loader.glob_result = glob(filename_pattern)
    if isempty(loader.glob_result)  # glob() fails with GLOB_NOMATCH
        @printf("Error: failed to glob pattern: %s\n", filename_pattern)
        exit(1)
    end

    if should_shuffle
        manual_seed(loader.shuffle_rng, UInt32(42 + process_rank))
        loader.shard_indices = Vector{Int32}(undef, length(loader.glob_result))
        init_identity_permutation(loader.shard_indices, length(loader.glob_result))
    end

    # inspect and validate all shards so we don't get any runtime errors later
    ntok_total = Int64(0)
    for shard_index in 0:length(loader.glob_result)-1
        shard_ntok = dataloader_load_shard_(loader, shard_index)
        @assert shard_ntok >= num_processes * B * T + 1
        ntok_total += shard_ntok
    end

    loader.buffer = Vector{UInt16}(undef, B * T + 1)
    loader.inputs = Vector{Int32}(undef, B * T)
    loader.targets = Vector{Int32}(undef, B * T)
    loader.num_tokens = ntok_total

    dataloader_reset(loader)
    return loader
end

function dataloader_load_batch(loader::DataLoader)
    @assert !loader.should_shuffle || !isempty(loader.intra_shard_indices)
    @assert loader.current_sample_idx < loader.shard_num_samples
    idx = loader.should_shuffle ? Int(loader.intra_shard_indices[loader.current_sample_idx+1]) : loader.current_sample_idx
    global_batch_offset_bytes = idx * loader.total_batch_size_bytes
    current_offset = Int64(loader.header_bytes + global_batch_offset_bytes + loader.local_batch_offset_bytes)
    B, T = loader.B, loader.T
    @fseekCheck(loader.tokens_file, Int(current_offset % Int32), SEEK_SET)  # (int) cast as in C
    @freadCheck(loader.buffer, loader.tokens_file)
    for i in 1:B*T
        loader.inputs[i] = loader.buffer[i]
        loader.targets[i] = loader.buffer[i+1]
    end
end

function dataloader_next_batch(loader::DataLoader)
    # if the next batch would go past the end of the file, advance the loader
    if loader.current_sample_idx >= loader.shard_num_samples
        dataloader_advance_(loader)
    end
    dataloader_load_batch(loader)
    loader.current_sample_idx += 1
    return nothing
end

function dataloader_free(loader::DataLoader)
    @fcloseCheck(loader.tokens_file)
    return nothing
end
