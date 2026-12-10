# parallel-for HPCCG: port of parallel-for/HPCCG/YAML_Element.{hpp,cpp} (BSD-3-Clause)

mutable struct YAML_Element
    key::String
    value::String
    children::Vector{YAML_Element}
end

YAML_Element(key_arg::AbstractString = "", value_arg::AbstractString = "") =
    YAML_Element(key_arg, value_arg, YAML_Element[])

getKey(e) = e.key

# `e` is a YAML_Element or a YAML_Doc
function add(e, key_arg::AbstractString, value_arg::AbstractString)
    e.value = ""
    element = YAML_Element(key_arg, value_arg)
    push!(e.children, element)
    return element
end

add(e, key_arg::AbstractString, value_arg::Integer) = add(e, key_arg, string(value_arg))
# operator<<(ostream&, double), as printf("%g") but inf/nan in lower case
add(e, key_arg::AbstractString, value_arg::Float64) = add(e, key_arg, lowercase(@sprintf("%g", value_arg)))

function Base.get(e::YAML_Element, key_arg::AbstractString)
    for child in e.children
        getKey(child) == key_arg && return child
    end
    return nothing
end

function printYAML(e::YAML_Element, space::String)
    yaml_line = space * e.key * ": " * e.value * "\n"
    space = space * "  "
    for child in e.children
        yaml_line = yaml_line * printYAML(child, space)
    end
    return yaml_line
end
