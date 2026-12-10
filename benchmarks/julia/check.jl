# Checks the ports without generating OpenMP code:
#
#   julia --project=benchmarks/julia benchmarks/julia/check.jl [dir|file.jl]...
#       parse every directive of the files with the OMP.jl front-end
#   julia --project=benchmarks/julia benchmarks/julia/check.jl --serial file.jl [args...]
#       run `main(args)` of file.jl with every directive replaced by its associated code

using OMP

const FE = OMP.Frontend

directive_macro(ex) = Meta.isexpr(ex, :macrocall) && (
    ex.args[1] in (Symbol("@pragma"), Symbol("@omp")) ||
    (Meta.isexpr(ex.args[1], :., 2) && ex.args[1].args[2] in (QuoteNode(Symbol("@pragma")), QuoteNode(Symbol("@omp")))))

macro_name(ex) = ex.args[1] isa Symbol ? ex.args[1] : ex.args[1].args[2].value

parse_directive(ex) =
    FE.parse_macro(Tuple(ex.args[3:end]), ex.args[2]; prefix = macro_name(ex) === Symbol("@pragma"))

"Calls `f(directive)` on every directive in `ex`, pushing parse errors to `errors`."
function foreach_directive(f, ex, errors::Vector{String})
    if directive_macro(ex)
        d = try
            parse_directive(ex)
        catch e
            push!(errors, sprint(showerror, e))
            return
        end
        f(d)
        d.body === nothing || foreach_directive(f, d.body, errors)
    elseif ex isa Expr
        foreach(a -> foreach_directive(f, a, errors), ex.args)
    end
end

function check_file(path::AbstractString)
    ex = Meta.parseall(read(path, String); filename = path)
    errors = String[]
    n = Ref(0)
    foreach_directive(_ -> n[] += 1, ex, errors)
    for e in ex.args
        (Meta.isexpr(e, :error) || Meta.isexpr(e, :incomplete)) && push!(errors, "$path: $(e.args[1])")
    end
    return n[], errors
end

"`ex` with every directive replaced by its associated code, as the base language program."
function elide(ex)
    if directive_macro(ex)
        body = parse_directive(ex).body
        body === nothing && return nothing
        return Meta.isexpr(body, :block) ? Expr(:let, Expr(:block), elide(body)) : elide(body)
    elseif Meta.isexpr(ex, :call, 2) && ex.args[1] === :include
        return Expr(:call, :include, elide, ex.args[2])
    elseif ex isa Expr
        return Expr(ex.head, map(elide, ex.args)...)
    end
    return ex
end

function run_serial(path::AbstractString, args::Vector{String})
    mod = Module(:Serial)
    Core.eval(mod, quote
        include(f::Function, p::AbstractString) = Base.include(f, $mod, p)
        include(p::AbstractString) = Base.include(elide, $mod, p)
        eval(x) = Core.eval($mod, x)
        const elide = $elide
    end)
    Base.include(elide, mod, abspath(path))
    return Core.eval(mod, :(main($args)))
end

function main(args::Vector{String})
    if !isempty(args) && args[1] == "--serial"
        run_serial(args[2], args[3:end])
        return
    end
    roots = isempty(args) ? [@__DIR__] : args
    files = String[]
    for r in roots
        isfile(r) ? push!(files, r) :
        for (dir, _, fs) in walkdir(r), f in fs
            endswith(f, ".jl") && push!(files, joinpath(dir, f))
        end
    end
    total, failed = 0, 0
    for f in sort(files)
        f == @__FILE__() && continue
        n, errors = check_file(f)
        total += n
        failed += length(errors)
        foreach(e -> println(stderr, e, "\n"), errors)
    end
    println("$(length(files)) files, $total directives, $failed errors")
    failed == 0 || exit(1)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
