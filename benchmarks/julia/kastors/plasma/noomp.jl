# KASTORS plasma: the *_seq binaries are the drivers built without OpenMP (Makefile.am)

"`include(noomp, file)`: `file` and the files it includes with every directive replaced by its associated code."
function noomp(ex)
    if Meta.isexpr(ex, :macrocall) && ex.args[1] === Symbol("@pragma")
        length(ex.args) > 3 || return nothing
        body = noomp(ex.args[end])
        return Meta.isexpr(body, :block) ? Expr(:let, Expr(:block), body) : body
    elseif Meta.isexpr(ex, :call, 2) && ex.args[1] === :include
        return Expr(:call, :include, noomp, ex.args[2])
    elseif ex isa Expr
        return Expr(ex.head, map(noomp, ex.args)...)
    end
    return ex
end
