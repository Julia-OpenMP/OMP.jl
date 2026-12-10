# BOTS knapsack: port of bots/omp-tasks/knapsack/knapsack.c (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF in (:none, :manual, :if) || error("knapsack has no $BOTS_CUTOFF cut-off version (BOTS_CUTOFF=none, manual or if)")

const MAX_ITEMS = 256

struct Item
    value::Cint
    weight::Cint
end

global best_so_far::Cint = 0
global number_of_tasks::Cint = 0
@pragma "omp threadprivate(number_of_tasks)"

function compare(a::Item, b::Item)::Cint
    c = Float64(a.value) / a.weight - Float64(b.value) / b.weight
    c > 0 && return -1
    c < 0 && return 1
    return 0
end

function read_input(filename::String, items::Vector{Item}, capacity::Ref{Cint}, n::Ref{Cint})
    if !isfile(filename)
        println(stderr, "open_input(\"$filename\") failed")
        return -1
    end
    # format of the input: #items capacity value1 weight1 ...
    v = parse.(Cint, split(read(filename, String)))
    n[] = v[1]
    capacity[] = v[2]
    for i in 1:n[]
        items[i] = Item(v[2i+1], v[2i+2])
    end
    # libc qsort, as its order of equivalent items is the C one
    ccall(:qsort, Cvoid, (Ptr{Item}, Csize_t, Csize_t, Ptr{Cvoid}), items, n[], sizeof(Item),
          @cfunction(compare, Cint, (Ref{Item}, Ref{Item})))
    return 0
end

# `struct item *e` is the index `e` in `items`; `int *sol` is the returned value
@static if BOTS_CUTOFF === :if
    function knapsack_par(items::Vector{Item}, e::Int, c::Cint, n::Cint, v::Cint, l::Cint)::Cint
        global number_of_tasks += Cint(1)
        c < 0 && return typemin(Cint)
        (n == 0 || c == 0) && return v
        @inbounds ub = Float64(v) + Float64(c * items[e].value ÷ items[e].weight)
        ub < best_so_far && return typemin(Cint)
        local with::Cint, without::Cint
        @pragma "omp task untied firstprivate(e, c, n, v, l) shared(without) if(l < bots_cutoff_value)" begin
            without = knapsack_par(items, e + 1, c, n - Cint(1), v, l + Cint(1))
        end
        @pragma "omp task untied firstprivate(e, c, n, v, l) shared(with) if(l < bots_cutoff_value)" begin
            @inbounds with = knapsack_par(items, e + 1, c - items[e].weight, n - Cint(1), v + items[e].value, l + Cint(1))
        end
        @pragma "omp taskwait"
        best = with > without ? with : without
        # racy update of best_so_far, as in the C
        best > best_so_far && (global best_so_far = best)
        return best
    end
elseif BOTS_CUTOFF === :manual
    function knapsack_par(items::Vector{Item}, e::Int, c::Cint, n::Cint, v::Cint, l::Cint)::Cint
        global number_of_tasks += Cint(1)
        c < 0 && return typemin(Cint)
        (n == 0 || c == 0) && return v
        @inbounds ub = Float64(v) + Float64(c * items[e].value ÷ items[e].weight)
        ub < best_so_far && return typemin(Cint)
        local with::Cint, without::Cint
        if l < bots_cutoff_value
            @pragma "omp task untied firstprivate(e, c, n, v, l) shared(without)" begin
                without = knapsack_par(items, e + 1, c, n - Cint(1), v, l + Cint(1))
            end
            @pragma "omp task untied firstprivate(e, c, n, v, l) shared(with)" begin
                @inbounds with = knapsack_par(items, e + 1, c - items[e].weight, n - Cint(1), v + items[e].value, l + Cint(1))
            end
            @pragma "omp taskwait"
        else
            without = knapsack_seq(items, e + 1, c, n - Cint(1), v)
            @inbounds with = knapsack_seq(items, e + 1, c - items[e].weight, n - Cint(1), v + items[e].value)
        end
        best = with > without ? with : without
        best > best_so_far && (global best_so_far = best)
        return best
    end
else
    function knapsack_par(items::Vector{Item}, e::Int, c::Cint, n::Cint, v::Cint, l::Cint)::Cint
        global number_of_tasks += Cint(1)
        c < 0 && return typemin(Cint)
        (n == 0 || c == 0) && return v
        @inbounds ub = Float64(v) + Float64(c * items[e].value ÷ items[e].weight)
        ub < best_so_far && return typemin(Cint)
        local with::Cint, without::Cint
        @pragma "omp task untied firstprivate(e, c, n, v, l) shared(without)" begin
            without = knapsack_par(items, e + 1, c, n - Cint(1), v, l + Cint(1))
        end
        @pragma "omp task untied firstprivate(e, c, n, v, l) shared(with)" begin
            @inbounds with = knapsack_par(items, e + 1, c - items[e].weight, n - Cint(1), v + items[e].value, l + Cint(1))
        end
        @pragma "omp taskwait"
        best = with > without ? with : without
        best > best_so_far && (global best_so_far = best)
        return best
    end
end

function knapsack_seq(items::Vector{Item}, e::Int, c::Cint, n::Cint, v::Cint)::Cint
    global number_of_tasks += Cint(1)
    c < 0 && return typemin(Cint)
    (n == 0 || c == 0) && return v
    @inbounds ub = Float64(v) + Float64(c * items[e].value ÷ items[e].weight)
    ub < best_so_far && return typemin(Cint)
    without = knapsack_seq(items, e + 1, c, n - Cint(1), v)
    @inbounds with = knapsack_seq(items, e + 1, c - items[e].weight, n - Cint(1), v + items[e].value)
    best = with > without ? with : without
    best > best_so_far && (global best_so_far = best)
    return best
end

function knapsack_main_par(items::Vector{Item}, c::Cint, n::Cint, sol::Ref{Cint})
    global best_so_far = typemin(Cint)
    @pragma "omp parallel" begin
        global number_of_tasks = 0
        @pragma "omp single" begin
            @pragma "omp task untied" begin
                sol[] = knapsack_par(items, 1, c, n, Cint(0), Cint(0))
            end
        end
        @pragma "omp critical" begin
            global bots_number_of_tasks += number_of_tasks % UInt64
        end
    end
    bots_verbose_mode != 0 && @printf("Best value for parallel execution is %d\n\n", sol[])
end

function knapsack_main_seq(items::Vector{Item}, c::Cint, n::Cint, sol::Ref{Cint})
    global best_so_far = typemin(Cint)
    global number_of_tasks = 0
    sol[] = knapsack_seq(items, 1, c, n, Cint(0))
    bots_verbose_mode != 0 && @printf("Best value for sequential execution is %d\n\n", sol[])
end

knapsack_check(sol_seq::Cint, sol_par::Cint) = sol_seq == sol_par ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL

function main(args)
    items = Vector{Item}(undef, MAX_ITEMS)
    n, capacity = Ref{Cint}(0), Ref{Cint}(0)
    sol_seq, sol_par = Ref{Cint}(0), Ref{Cint}(0)
    bots_main(args; name = "Knapsack",
        parameters = () -> bots_arg_file,
        check_uses_seq_result = true,
        arg_file = "",
        cutoff_default = 24,
        app_init = () -> read_input(bots_arg_file, items, capacity, n),
        kernel = () -> knapsack_main_par(items, capacity[], n[], sol_par),
        kernel_seq = () -> knapsack_main_seq(items, capacity[], n[], sol_seq),
        check = () -> knapsack_check(sol_seq[], sol_par[]))
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
