# parallel-for CloverLeaf: Fortran (gfortran) output editing used by the WRITE statements of the
# CloverLeaf sources (GPL-3.0-or-later)

# Exponent part of Ew.d: E+dd, or +ddd when |e| > 99
fexp(e::Int) = abs(e) <= 99 ? "E" * (e < 0 ? "-" : "+") * lpad(abs(e), 2, '0') :
               (e < 0 ? "-" : "+") * lpad(abs(e), 3, '0')

ffit(s::String, w::Int) = length(s) <= w ? lpad(s, w) : "*"^w

"Aw"
fa(s::AbstractString, w::Int) = length(s) >= w ? first(s, w) : lpad(s, w)

"Iw"
fi(i::Integer, w::Int) = ffit(string(i), w)

"Fw.d"
ff(x::Float64, w::Int, d::Int) = ffit(@sprintf("%.*f", d, x), w)

"Ew.d (scale factor 0: 0.ddddE+ee)"
function fe(x::Float64, w::Int, d::Int)
    if x == 0
        m, e = "0." * "0"^d, 0
    else
        s = @sprintf("%.*e", d - 1, abs(x))
        p = findfirst('e', s)
        m, e = "0." * s[1:1] * s[3:p-1], parse(Int, s[p+1:end]) + 1
    end
    s = (x < 0 ? "-" : "") * m * fexp(e)
    length(s) > w && (s = replace(s, "0." => ".", count = 1))
    return ffit(s, w)
end

"1PEw.d (d.ddE+ee)"
function fpe(x::Float64, w::Int, d::Int)
    s = @sprintf("%.*e", d, x)
    p = findfirst('e', s)
    return ffit(s[1:p-1] * fexp(parse(Int, s[p+1:end])), w)
end

# List-directed REAL(8): 17 significant digits, F form in 0.1 <= |x| < 1e17, else E form
function list_real(x::Float64)
    s = @sprintf("%.16e", x)
    p = findfirst('e', s)
    e = parse(Int, s[p+1:end])
    if x == 0 || -1 <= e <= 16
        f = @sprintf("%.*f", x == 0 ? 16 : 16 - e, x)
        e == 16 && (f *= ".")
        return lpad(f, 20) * " "^5
    end
    return lpad(s[1:p-1] * "E" * (e < 0 ? "-" : "+") * lpad(abs(e), 3, '0'), 25)
end

list_item(x::AbstractString) = x
list_item(x::Integer) = lpad(x, 11)
list_item(x::Float64) = list_real(x)

"List-directed `WRITE(io,*) items...`: blank before every item but between two strings."
function write_list(io::IO, items...)
    buf = IOBuffer()
    prev_char = false
    for (n, x) in enumerate(items)
        (n == 1 || !(x isa AbstractString && prev_char)) && print(buf, ' ')
        print(buf, list_item(x))
        prev_char = x isa AbstractString
    end
    println(io, String(take!(buf)))
end
