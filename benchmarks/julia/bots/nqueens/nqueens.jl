# BOTS nqueens: port of bots/omp-tasks/nqueens/nqueens.c (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

const solutions = Cint[1, 0, 0, 2, 10, 4, 40, 92, 352, 724, 2680, 14200, 73712, 365596]
const MAX_SOLUTIONS = length(solutions)

const total_count = Ref{Cint}(0)

function ok(n::Int, a::Vector{Int8})::Bool
    @inbounds for i in 0:n-1
        p = a[i+1]
        for j in i+1:n-1
            q = a[j+1]
            if q == p || q == p - (j - i) || q == p + (j - i)
                return false
            end
        end
    end
    return true
end

# `int *solutions` of nqueens_ser: the count is returned
function nqueens_ser(n::Int, j::Int, a::Vector{Int8})::Cint
    n == j && return 1
    solutions = Cint(0)
    for i in 0:n-1
        @inbounds a[j+1] = i % Int8
        if ok(j + 1, a)
            solutions += nqueens_ser(n, j + 1, a)
        end
    end
    return solutions
end

# `int *solutions` of nqueens: a Ref to the caller's counter (`Ref(csols, i)` for csols[i])
@static if BOTS_CUTOFF === :if
    function nqueens(n::Int, j::Int, a::Vector{Int8}, solutions::Ref{Cint}, depth::Int)
        if n == j
            solutions[] = 1
            return
        end
        solutions[] = 0
        csols = zeros(Cint, n)
        for i in 0:n-1
            @pragma "omp task untied if(depth < bots_cutoff_value)" begin
                b = Vector{Int8}(undef, n)
                copyto!(b, 1, a, 1, j)
                @inbounds b[j+1] = i % Int8
                if ok(j + 1, b)
                    nqueens(n, j + 1, b, Ref(csols, i + 1), depth + 1)
                end
            end
        end
        @pragma "omp taskwait"
        for i in 1:n
            solutions[] += csols[i]
        end
    end
elseif BOTS_CUTOFF === :final
    function nqueens(n::Int, j::Int, a::Vector{Int8}, solutions::Ref{Cint}, depth::Int)
        if n == j
            solutions[] += 1
            return
        end
        local csols::Vector{Cint}
        final = omp_in_final() != 0
        if !final
            solutions[] = 0
            csols = zeros(Cint, n)
        end
        for i in 0:n-1
            @pragma "omp task untied final(depth + 1 >= bots_cutoff_value) mergeable" begin
                if omp_in_final() != 0 && depth + 1 > bots_cutoff_value
                    b = a
                    sol = solutions
                else
                    b = Vector{Int8}(undef, n)
                    copyto!(b, 1, a, 1, j)
                    sol = Ref(csols, i + 1)
                end
                @inbounds b[j+1] = i % Int8
                if ok(j + 1, b)
                    nqueens(n, j + 1, b, sol, depth + 1)
                end
            end
        end
        @pragma "omp taskwait"
        if !final
            for i in 1:n
                solutions[] += csols[i]
            end
        end
    end
elseif BOTS_CUTOFF === :manual
    function nqueens(n::Int, j::Int, a::Vector{Int8}, solutions::Ref{Cint}, depth::Int)
        if n == j
            solutions[] = 1
            return
        end
        solutions[] = 0
        csols = zeros(Cint, n)
        for i in 0:n-1
            if depth < bots_cutoff_value
                @pragma "omp task untied" begin
                    b = Vector{Int8}(undef, n)
                    copyto!(b, 1, a, 1, j)
                    @inbounds b[j+1] = i % Int8
                    if ok(j + 1, b)
                        nqueens(n, j + 1, b, Ref(csols, i + 1), depth + 1)
                    end
                end
            else
                @inbounds a[j+1] = i % Int8
                if ok(j + 1, a)
                    @inbounds csols[i+1] = nqueens_ser(n, j + 1, a)
                end
            end
        end
        @pragma "omp taskwait"
        for i in 1:n
            solutions[] += csols[i]
        end
    end
else
    function nqueens(n::Int, j::Int, a::Vector{Int8}, solutions::Ref{Cint}, depth::Int)
        if n == j
            solutions[] = 1
            return
        end
        solutions[] = 0
        csols = zeros(Cint, n)
        for i in 0:n-1
            @pragma "omp task untied" begin
                b = Vector{Int8}(undef, n)
                copyto!(b, 1, a, 1, j)
                @inbounds b[j+1] = i % Int8
                if ok(j + 1, b)
                    nqueens(n, j + 1, b, Ref(csols, i + 1), depth)  # depth as in the C (FIXME there)
                end
            end
        end
        @pragma "omp taskwait"
        for i in 1:n
            solutions[] += csols[i]
        end
    end
end

function find_queens(size::Int)
    total_count[] = 0
    @bots_message("Computing N-Queens algorithm (n=%d) ", size)
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            a = Vector{Int8}(undef, size)
            nqueens(size, 0, a, total_count, 0)
        end
    end
    @bots_message(" completed!\n")
end

function verify_queens(size::Int)
    size > MAX_SOLUTIONS && return BOTS_RESULT_NA
    total_count[] == solutions[size] && return BOTS_RESULT_SUCCESSFUL
    return BOTS_RESULT_UNSUCCESSFUL
end

main(args) = bots_main(args; name = "N Queens",
    parameters = () -> "N=$bots_arg_size",
    arg_size = (14, "Board size"),
    cutoff_default = 3,
    kernel = () -> find_queens(bots_arg_size),
    check = () -> verify_queens(bots_arg_size))

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
