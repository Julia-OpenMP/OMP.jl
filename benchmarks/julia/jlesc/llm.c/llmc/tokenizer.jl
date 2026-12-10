# jlesc llm.c: port of jlesc/openmp/llm.c/llmc/tokenizer.h (MIT)

mutable struct Tokenizer
    vocab_size::UInt32
    token_table::Vector{Vector{UInt8}}
    init_ok::Bool
    eot_token::Int
end

function safe_printf(piece::Union{Nothing,Vector{UInt8}})
    (piece === nothing || isempty(piece)) && return
    # single-byte tokens: only the printable ones
    if length(piece) == 1 && !(0x20 <= piece[1] <= 0x7e || piece[1] in 0x09:0x0d)
        return
    end
    write(stdout, piece)
    return
end

function tokenizer_init(filename::AbstractString)
    file = try
        open(filename, "r")
    catch
        print("---\n")
        @printf("WARNING: Failed to open the tokenizer file %s\n", filename)
        print("The Tokenizer is a new feature added April 14 2024.\n")
        print("Re-run `python train_gpt2.py` to write it\n")
        print("---\n")
        return Tokenizer(0, Vector{UInt8}[], false, 0)
    end
    header = Vector{UInt32}(undef, 256)
    @freadCheck(header, file)
    @assert header[1] == 20240328
    version = Int(header[2])
    vocab_size = header[3]
    if version == 1
        @assert vocab_size == 50257
        eot_token = 50256
    elseif version == 2
        eot_token = Int(header[4])
    else
        @printf(stderr, "Tokenizer model file %s has bad version: %d\n", filename, version)
        exit(1)
    end
    len = Vector{UInt8}(undef, 1)
    token_table = Vector{Vector{UInt8}}(undef, vocab_size)
    for i in 1:vocab_size
        @freadCheck(len, file)
        @assert len[1] > 0
        token_bytes = Vector{UInt8}(undef, len[1])
        @freadCheck(token_bytes, file)
        token_table[i] = token_bytes
    end
    @fcloseCheck(file)
    return Tokenizer(vocab_size, token_table, true, eot_token)
end

function tokenizer_decode(tokenizer::Tokenizer, token_id::UInt32)
    tokenizer.init_ok || return nothing
    if token_id < tokenizer.vocab_size
        return tokenizer.token_table[token_id+1]
    end
    @printf("invalid token id %u!\n", token_id)
    return nothing
end
