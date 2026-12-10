# parallel-for HPCCG: port of parallel-for/HPCCG/YAML_Doc.{hpp,cpp} (BSD-3-Clause)

# A YAML_Element (key, value, children) with the report's name and destination
mutable struct YAML_Doc
    key::String
    value::String
    children::Vector{YAML_Element}
    miniAppName::String
    miniAppVersion::String
    destinationDirectory::String
    destinationFileName::String
end

YAML_Doc(miniApp_Name::AbstractString, miniApp_Version::AbstractString,
         destination_Directory::AbstractString = "", destination_FileName::AbstractString = "") =
    YAML_Doc("", "", YAML_Element[], miniApp_Name, miniApp_Version, destination_Directory, destination_FileName)

function Base.get(doc::YAML_Doc, key_arg::AbstractString)
    for child in doc.children
        getKey(child) == key_arg && return child
    end
    return nothing
end

function generateYAML(doc::YAML_Doc)
    yaml = ""
    yaml = yaml * "Mini-Application Name: " * doc.miniAppName * "\n"
    yaml = yaml * "Mini-Application Version: " * doc.miniAppVersion * "\n"
    for child in doc.children
        yaml = yaml * printYAML(child, "")
    end

    sdate = Libc.strftime("%Y_%m_%d__%H_%M_%S", time())

    if doc.destinationFileName == ""
        filename = doc.miniAppName * "-" * doc.miniAppVersion * "_"
    else
        filename = doc.destinationFileName
    end
    filename = filename * sdate * ".yaml"
    if doc.destinationDirectory != "" && doc.destinationDirectory != "."
        isdir(doc.destinationDirectory) || mkdir(doc.destinationDirectory)
        filename = doc.destinationDirectory * "/" * doc.destinationFileName
    else
        filename = "./" * filename
    end

    write(filename, yaml)
    return yaml
end
