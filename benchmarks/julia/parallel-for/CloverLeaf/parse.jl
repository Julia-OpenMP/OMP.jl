# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/parse.f90 (GPL-3.0-or-later)
# A Fortran unit is a list of lines read in sequence (no file: clover.in.tmp is kept in memory).
# The unused clover_case_change, clover_isitanint_mod and parse_getlval are not ported.

mutable struct ParseUnit
    lines::Vector{String}
    pos::Int  # lines read
end

ParseUnit(lines::Vector{String}) = ParseUnit(lines, 0)

const len_max = g_len_max
const dummy = 0

global iu::ParseUnit = ParseUnit(String[])

global mask::String = ""
global line::String = ""
global here::String = ""
global sel::String = ""
global rest::String = ""

global g_in::ParseUnit = ParseUnit(String[])

# Substring s(i:j) of the blank-padded Fortran string s
fsub(s::AbstractString, i::Int, j::Int) = String(rpad(s, j)[i:j])

function parse_init(iunit::ParseUnit, cmask::AbstractString)
    global iu, mask, line, here, rest
    iu = iunit
    mask = cmask
    line = ""
    here = ""
    rest = ""

    iunit.pos = 0  # REWIND

    return 0
end

function parse_getline(dummy::Int)::Int
    global line, here, sel, rest

    while true
        iu.pos >= length(iu.lines) && return -1  # end of file
        iu.pos += 1
        b = collect(codeunits(iu.lines[iu.pos]))
        resize!(b, min(length(b), 100))  # FMT='(a100)'

        for i in eachindex(b)
            (b[i] < 32 || b[i] > 128) && (b[i] = UInt8(' '))
        end

        l = String(strip(String(b), ' '))

        s = findfirst('!', l)
        s === nothing || (l = String(rstrip(l[1:s-1], ' ')))
        s = findfirst(';', l)
        s === nothing || (l = String(rstrip(l[1:s-1], ' ')))

        if abs(dummy) != 1
            l = map(c -> 'A' <= c <= 'Z' ? c + 32 : c, l)
        end

        if dummy < 0
            line = l
        else
            l = replace(l, '=' => ' ', ',' => ' ')

            if fsub(l, 1, 8) != "*select:"
                if fsub(l, 1, 1) == "*"
                    s = something(findfirst(' ', l), length(l) + 1)
                    nugget = String(rstrip(l[1:s-1]))
                    if fsub(nugget, 2, 4) == "end"
                        nugget = "*" * rstrip(fsub(nugget, 5, len_max))

                        s = something(findlast('*', here), 0)

                        parse_out = parse_scan(sel, nugget)
                        if sel != "" && parse_out > 0
                            nugget = ""
                        end

                        if nugget != ""
                            string_temp1 = s == 0 ? "" : String(rstrip(here[s:end]))
                            string_temp2 = nugget
                            if string_temp1 != string_temp2
                                write_list(stdout, "l:      ", strip(l))
                                write_list(stdout, "nugget: ", strip(nugget))
                                write_list(stdout, "here:   ", strip(here))
                                write_list(stdout, "sel:    ", strip(sel))
                                report_error("parse_getline", "Unmatched */*end pair.")
                            else
                                if mask == here
                                    here = here[1:s-1]
                                    rest = "returned_before_eof"
                                    return -1
                                end
                                here = here[1:s-1]
                            end
                        end
                    else
                        parse_out = parse_scan(sel, nugget)
                        if sel != "" && parse_out > 0
                            nugget = ""
                        end

                        here = rstrip(here) * nugget
                        rest == "returned_before_eof" && (rest = "")
                        rest = String(rstrip(rstrip(rest) * fsub(l, s, len_max)))
                    end
                    line = ""
                else
                    if here == mask || mask == ""
                        line = l
                    else
                        line = ""
                    end
                end
            else
                sel = String(rstrip(fsub(l, 9, len_max)))
                line = ""
            end
        end

        any(!=(' '), line) && break
    end

    return 0
end

function parse_getword(wrap::Bool)::String
    global line

    line = String(lstrip(line, ' '))

    s = something(findfirst(' ', line), length(line) + 1)

    temp = line[1:s-1]

    if temp == "\\" || (temp == "" && wrap)
        temp = ""
        stat = parse_getline(dummy)
        stat == 0 && (temp = parse_getword(wrap))
        return temp
    else
        line = s < length(line) ? String(rstrip(line[s+1:end], ' ')) : ""
        return temp
    end
end

function parse_getival(word::AbstractString)::Int
    w = filter(!=(' '), first(word, 7))  # FMT="(I7)"
    temp = isempty(w) ? 0 : tryparse(Int, w)

    temp === nothing && report_error("parse_getival", "Error attempting to convert to integer:" * word)

    return temp
end

function parse_getrval(word::AbstractString)::Float64
    '.' in word || (word = rstrip(word) * ".0")

    w = filter(!=(' '), first(word, 27))  # FMT="(E27.20)"
    temp = isempty(w) ? 0.0 : tryparse(Float64, replace(w, r"[dDqQ]" => "e"))

    temp === nothing && report_error("parse_getrval", "Error attempting to convert to real:" * word)

    return temp
end

function parse_scan(string::AbstractString, set::AbstractString)::Int
    r = findfirst(rstrip(set), string)
    return r === nothing ? 0 : first(r)
end
