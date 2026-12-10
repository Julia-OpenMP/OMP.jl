# BOTS concom: port of bots/omp-tasks/concom/concom.c (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :none || error("concom has no $BOTS_CUTOFF cut-off version (BOTS_CUTOFF=none only)")

const RAND_MAX = Cint(2147483647)

# node ids are 0-based as in the C
struct Node
    n::Cint
    neighbor::Vector{Cint}
end

global nodes::Vector{Node} = Node[]
global visited::Vector{Cint} = Cint[]
global components::Vector{Cint} = Cint[]

function linkable(N1::Cint, N2::Cint)::Bool
    N1 == N2 && return false
    nodes[N1+1].n >= bots_arg_size_1 && return false
    nodes[N2+1].n >= bots_arg_size_1 && return false
    for i in 1:nodes[N1+1].n
        nodes[N1+1].neighbor[i] == N2 && return false
    end
    return true
end

function initialize()
    global nodes = [Node(0, Vector{Cint}(undef, bots_arg_size_1)) for i in 1:bots_arg_size]
    global visited = Vector{Cint}(undef, bots_arg_size)
    global components = Vector{Cint}(undef, bots_arg_size)
    ccall(:srand, Cvoid, (Cuint,), 1)  # the C program's unseeded libc rand (Julia's runtime reseeds it)
    for i in 1:bots_arg_size_2
        RN = ccall(:rand, Cint, ()) / Float64(RAND_MAX)
        N1 = trunc(Cint, (bots_arg_size - 1) * RN)
        RN = ccall(:rand, Cint, ()) / Float64(RAND_MAX)
        N2 = trunc(Cint, (bots_arg_size - 1) * RN)
        if linkable(N1, N2)
            a, b = nodes[N1+1], nodes[N2+1]
            a.neighbor[a.n+1] = N2
            b.neighbor[b.n+1] = N1
            nodes[N1+1] = Node(a.n + Cint(1), a.neighbor)
            nodes[N2+1] = Node(b.n + Cint(1), b.neighbor)
        end
    end
end

function CC_par(i::Cint, cc::Cint)
    if @inbounds visited[i+1] == 0
        bots_verbose_mode != 0 && @printf("Adding node %d to component %d\n", i, cc)
        @pragma "omp critical" begin
            @inbounds visited[i+1] = 1
            @inbounds components[cc+1] += Cint(1)
        end
        for j in 1:nodes[i+1].n
            n = @inbounds nodes[i+1].neighbor[j]
            @pragma "omp task untied firstprivate(i, cc)" begin
                CC_par(n, cc)
            end
        end
        @pragma "omp taskwait"
    end
end

function CC_seq(i::Cint, cc::Cint)
    if @inbounds visited[i+1] == 0
        bots_verbose_mode != 0 && @printf("Adding node %d to component %d\n", i, cc)
        @inbounds visited[i+1] = 1
        @inbounds components[cc+1] += Cint(1)
        for j in 1:nodes[i+1].n
            n = @inbounds nodes[i+1].neighbor[j]
            CC_seq(n, cc)
        end
    end
end

function cc_init()
    for i in 1:bots_arg_size
        visited[i] = 0
        components[i] = 0
    end
end

function cc_par(cc::Ref{Cint})
    cc[] = 0
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task untied" begin
                for i in Cint(0):Cint(bots_arg_size - 1)
                    if visited[i+1] == 0
                        @pragma "omp task untied firstprivate(i, cc)" begin
                            CC_par(i, cc[])
                        end
                        @pragma "omp taskwait"
                        cc[] += Cint(1)
                    end
                end
            end
        end
    end
end

# calls CC_par, as the C does
function cc_seq(cc::Ref{Cint})
    cc[] = 0
    for i in Cint(0):Cint(bots_arg_size - 1)
        if visited[i+1] == 0
            CC_par(i, cc[])
            cc[] += Cint(1)
        end
    end
end

function cc_check(ccs::Cint, ccp::Cint)
    bots_verbose_mode != 0 && @printf("Sequential = %d CC, Parallel =%d CC\n", ccs, ccp)
    return ccs == ccp ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL
end

function main(args)
    ccs, ccp = Ref{Cint}(0), Ref{Cint}(0)
    bots_main(args; name = "Connected Components",
        parameters = () -> "N=$bots_arg_size,L=$bots_arg_size_2,M=$bots_arg_size_1",
        check_uses_seq_result = true,
        arg_size = (100000, "Number of nodes"),
        arg_size_1 = (20, "Maximum number of neighbors per node"),
        arg_size_2 = (100000, "Number of links in the entire graph"),
        app_init = initialize,
        kernel_init = cc_init,
        kernel = () -> cc_par(ccp),
        seq_init = cc_init,
        kernel_seq = () -> cc_seq(ccs),
        check = () -> cc_check(ccs[], ccp[]))
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
