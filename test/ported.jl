# Test suites of other OpenMP implementations, ported to Julia (see each directory's README).
# Each file runs in its own module and testset. A file using a directive that OMP.jl cannot
# generate code for yet, or that its front-end rejects, is broken, not failed: the first such
# directive of each is tallied.
#
#     julia --project=test test/ported.jl [paths relative to test/, e.g. llvm/tasking]
using Test
using OMP

const SUITES = ("llvm", "gcc", "xkomp")

unwrap(e) = e isa LoadError ? unwrap(e.error) : e

# the ICVs that tests set (e.g. for `OMP_NUM_THREADS` in the original), restored after each
function get_icvs()
    kind, chunk = Ref{omp_sched_t}(), Ref{Cint}()
    omp_get_schedule(kind, chunk)
    return (omp_get_max_threads(), omp_get_dynamic(), omp_get_max_active_levels(), kind[], chunk[])
end

function set_icvs((nthreads, dynamic, levels, kind, chunk))
    omp_set_num_threads(nthreads)
    omp_set_dynamic(dynamic)
    omp_set_max_active_levels(levels)
    omp_set_schedule(kind, chunk)
end

function run_ported(path::AbstractString, unsupported::Dict{String,Int})
    m = Core.eval(Main, Expr(:module, true, gensym(:ported), Expr(:block)))
    icvs = get_icvs()
    try
        Base.include(m, path)
    catch e
        e = unwrap(e)
        key = e isa OMP.Frontend.UnsupportedDirectiveError ? string(e.directive.name) :
              e isa OpenMPSyntaxError ? "front-end rejection" : rethrow()
        unsupported[key] = get(unsupported, key, 0) + 1
        @test_broken false
    finally
        set_icvs(icvs)
    end
end

# helpers (`*.h.jl`, translated headers) are included by the tests
ported_files(dir) = [joinpath(root, f) for (root, _, files) in walkdir(dir) for f in sort(files)
                     if endswith(f, ".jl") && !endswith(f, ".h.jl")]

let unsupported = Dict{String,Int}()
    selected(path) = isempty(ARGS) || any(a -> startswith(relpath(path, @__DIR__), normpath(a)), ARGS)
    for suite in SUITES
        files = filter(selected, ported_files(joinpath(@__DIR__, suite)))
        isempty(files) && continue
        @testset "$suite" verbose = !isempty(ARGS) begin
            for path in files
                @testset "$(relpath(path, @__DIR__))" begin
                    run_ported(path, unsupported)
                end
            end
        end
    end
    isempty(unsupported) || println("Ported tests blocked by an unsupported directive: ",
                                    join(("$d ($n)" for (d, n) in sort!(collect(unsupported); by = last, rev = true)), ", "))
end
