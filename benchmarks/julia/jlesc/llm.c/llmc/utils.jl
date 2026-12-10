# jlesc llm.c: port of jlesc/openmp/llm.c/llmc/utils.h (MIT)
using Printf

const SEEK_SET, SEEK_CUR, SEEK_END = 0, 1, 2

function fopen_check(path::AbstractString, mode::AbstractString, file, line)
    fp = try
        open(path, replace(mode, "b" => ""))
    catch
        @printf(stderr, "Error: Failed to open file '%s' at %s:%d\n", path, file, line)
        print(stderr, "Error details:\n")
        @printf(stderr, "  File: %s\n", file)
        @printf(stderr, "  Line: %d\n", line)
        @printf(stderr, "  Path: %s\n", path)
        @printf(stderr, "  Mode: %s\n", mode)
        print(stderr, "---> HINT 1: dataset files/code have moved to dev/data recently (May 20, 2024). You may have to mv them from the legacy data/ dir to dev/data/(dataset), or re-run the data preprocessing script. Refer back to the main README\n")
        print(stderr, "---> HINT 2: possibly try to re-run `python train_gpt2.py`\n")
        exit(1)
    end
    return fp
end

"Reads `length(buf)` elements into `buf` (C `fread(buf, sizeof(T), length(buf), fp)`)."
function fread_check(buf::Array{T}, fp::IOStream, file, line) where {T}
    nmemb = length(buf)
    result = min(nmemb, (filesize(fp) - position(fp)) ÷ sizeof(T))
    GC.@preserve buf unsafe_read(fp, pointer(buf), result * sizeof(T))
    if result != nmemb
        @printf(stderr, "Error: Unexpected end of file at %s:%d\n", file, line)
        print(stderr, "Error details:\n")
        @printf(stderr, "  File: %s\n", file)
        @printf(stderr, "  Line: %d\n", line)
        @printf(stderr, "  Expected elements: %d\n", nmemb)
        @printf(stderr, "  Read elements: %d\n", result)
        exit(1)
    end
    return nothing
end

fclose_check(fp::IOStream, file, line) = close(fp)

function fseek_check(fp::IOStream, off::Integer, whence::Integer, file, line)
    base = whence == SEEK_SET ? 0 : whence == SEEK_CUR ? position(fp) : filesize(fp)
    if whence in (SEEK_SET, SEEK_CUR, SEEK_END) && base + off >= 0
        seek(fp, base + off)
        return nothing
    end
    @printf(stderr, "Error: Failed to seek in file at %s:%d\n", file, line)
    print(stderr, "Error details:\n")
    @printf(stderr, "  Offset: %d\n", off)
    @printf(stderr, "  Whence: %d\n", whence)
    @printf(stderr, "  File:   %s\n", file)
    @printf(stderr, "  Line:   %d\n", line)
    exit(1)
end

macro fopenCheck(path, mode)
    esc(:(fopen_check($path, $mode, $(string(__source__.file)), $(__source__.line))))
end
macro freadCheck(buf, fp)
    esc(:(fread_check($buf, $fp, $(string(__source__.file)), $(__source__.line))))
end
macro fcloseCheck(fp)
    esc(:(fclose_check($fp, $(string(__source__.file)), $(__source__.line))))
end
macro fseekCheck(fp, off, whence)
    esc(:(fseek_check($fp, $off, $whence, $(string(__source__.file)), $(__source__.line))))
end
