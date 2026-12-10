# BOTS sort: port of bots/omp-tasks/sort/sort.c (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF === :none || error("sort has no $BOTS_CUTOFF cut-off version (BOTS_CUTOFF=none only)")

const ELM = Clong

const DESC_ARG_SIZE = "Array size"
const DESC_ARG_CUTOFF = "Sequential Merge cutoff value"
const DESC_ARG_CUTOFF_1 = "Sequential Quicksort cutoff value"
const DESC_ARG_CUTOFF_2 = "Sequential Insertion cutoff value"

# C pointers into `array` or `tmp` are (vector, 1-based index) pairs
global array::Vector{ELM} = ELM[]
global tmp::Vector{ELM} = ELM[]

global rand_nxt::Culong = 0

function my_rand()
    global rand_nxt = rand_nxt * Culong(1103515245) + Culong(12345)
    return rand_nxt
end

my_srand(seed) = (global rand_nxt = seed)

@inline function med3(a::ELM, b::ELM, c::ELM)
    if a < b
        if b < c
            return b
        else
            return a < c ? c : a
        end
    else
        if b > c
            return b
        else
            return a > c ? c : a
        end
    end
end

@inline choose_pivot(x::Vector{ELM}, low::Int, high::Int) = @inbounds med3(x[low], x[high], x[low+(high-low)÷2])

function seqpart(x::Vector{ELM}, low::Int, high::Int)
    curr_low = low
    curr_high = high
    pivot = choose_pivot(x, low, high)
    @inbounds while true
        while (h = x[curr_high]) > pivot
            curr_high -= 1
        end
        while (l = x[curr_low]) < pivot
            curr_low += 1
        end
        curr_low >= curr_high && break
        x[curr_high] = l
        curr_high -= 1
        x[curr_low] = h
        curr_low += 1
    end
    return curr_high < high ? curr_high : curr_high - 1
end

function insertion_sort(x::Vector{ELM}, low::Int, high::Int)
    @inbounds for q in low+1:high
        a = x[q]
        p = q - 1
        while p >= low && (b = x[p]) > a
            x[p+1] = b
            p -= 1
        end
        x[p+1] = a
    end
end

function seqquick(x::Vector{ELM}, low::Int, high::Int)
    while high - low >= bots_app_cutoff_value_2
        p = seqpart(x, low, high)
        seqquick(x, low, p)
        low = p + 1
    end
    insertion_sort(x, low, high)
end

function seqmerge(src::Vector{ELM}, low1::Int, high1::Int, low2::Int, high2::Int, dest::Vector{ELM}, lowdest::Int)
    @inbounds begin
        if low1 < high1 && low2 < high2
            a1 = src[low1]
            a2 = src[low2]
            while true
                if a1 < a2
                    dest[lowdest] = a1
                    lowdest += 1
                    low1 += 1
                    a1 = src[low1]
                    low1 >= high1 && break
                else
                    dest[lowdest] = a2
                    lowdest += 1
                    low2 += 1
                    a2 = src[low2]
                    low2 >= high2 && break
                end
            end
        end
        if low1 <= high1 && low2 <= high2
            a1 = src[low1]
            a2 = src[low2]
            while true
                if a1 < a2
                    dest[lowdest] = a1
                    lowdest += 1
                    low1 += 1
                    low1 > high1 && break
                    a1 = src[low1]
                else
                    dest[lowdest] = a2
                    lowdest += 1
                    low2 += 1
                    low2 > high2 && break
                    a2 = src[low2]
                end
            end
        end
    end
    if low1 > high1
        unsafe_copyto!(dest, lowdest, src, low2, high2 - low2 + 1)
    else
        unsafe_copyto!(dest, lowdest, src, low1, high1 - low1 + 1)
    end
end

function binsplit(val::ELM, x::Vector{ELM}, low::Int, high::Int)
    @inbounds while low != high
        mid = low + ((high - low + 1) >> 1)
        if val <= x[mid]
            high = mid - 1
        else
            low = mid
        end
    end
    return @inbounds x[low] > val ? low - 1 : low
end

function cilkmerge_par(src::Vector{ELM}, low1::Int, high1::Int, low2::Int, high2::Int, dest::Vector{ELM}, lowdest::Int)
    if high2 - low2 > high1 - low1
        low1, low2 = low2, low1
        high1, high2 = high2, high1
    end
    if high2 < low2
        unsafe_copyto!(dest, lowdest, src, low1, high1 - low1)  # one element short, as in the C
        return
    end
    if high2 - low2 < bots_app_cutoff_value
        seqmerge(src, low1, high1, low2, high2, dest, lowdest)
        return
    end
    split1 = ((high1 - low1 + 1) ÷ 2) + low1
    split2 = binsplit(@inbounds(src[split1]), src, low2, high2)
    lowsize = split1 - low1 + split2 - low2
    @inbounds dest[lowdest+lowsize+1] = src[split1]
    @pragma "omp task untied" cilkmerge_par(src, low1, split1 - 1, low2, split2, dest, lowdest)
    @pragma "omp task untied" cilkmerge_par(src, split1 + 1, high1, split2 + 1, high2, dest, lowdest + lowsize + 2)
    @pragma "omp taskwait"
    return
end

function cilksort_par(x::Vector{ELM}, low::Int, t::Vector{ELM}, tmp::Int, size::Int)
    quarter = size ÷ 4
    if size < bots_app_cutoff_value_1
        seqquick(x, low, low + size - 1)
        return
    end
    A = low
    tmpA = tmp
    B = A + quarter
    tmpB = tmpA + quarter
    C = B + quarter
    tmpC = tmpB + quarter
    D = C + quarter
    tmpD = tmpC + quarter

    @pragma "omp task untied" cilksort_par(x, A, t, tmpA, quarter)
    @pragma "omp task untied" cilksort_par(x, B, t, tmpB, quarter)
    @pragma "omp task untied" cilksort_par(x, C, t, tmpC, quarter)
    @pragma "omp task untied" cilksort_par(x, D, t, tmpD, size - 3 * quarter)
    @pragma "omp taskwait"

    @pragma "omp task untied" cilkmerge_par(x, A, A + quarter - 1, B, B + quarter - 1, t, tmpA)
    @pragma "omp task untied" cilkmerge_par(x, C, C + quarter - 1, D, low + size - 1, t, tmpC)
    @pragma "omp taskwait"

    cilkmerge_par(t, tmpA, tmpC - 1, tmpC, tmpA + size - 1, x, A)
end

function scramble_array(array::Vector{ELM})
    n = Culong(bots_arg_size)
    for i in Culong(0):n-1
        j = my_rand()
        j = j % n
        @inbounds array[i+1], array[j+1] = array[j+1], array[i+1]
    end
end

function fill_array(array::Vector{ELM})
    my_srand(1)
    for i in 0:bots_arg_size-1
        @inbounds array[i+1] = i
    end
end

function sort_init()
    if bots_arg_size < 4
        @bots_message("%s can not be less than 4, using 4 as a parameter.\n", DESC_ARG_SIZE)
        global bots_arg_size = 4
    end
    if bots_app_cutoff_value < 2
        @bots_message("%s can not be less than 2, using 2 as a parameter.\n", DESC_ARG_CUTOFF)
        global bots_app_cutoff_value = 2
    elseif bots_app_cutoff_value > bots_arg_size
        @bots_message("%s can not be greather than vector size, using %d as a parameter.\n", DESC_ARG_CUTOFF, bots_arg_size)
        global bots_app_cutoff_value = bots_arg_size
    end
    if bots_app_cutoff_value_1 > bots_arg_size
        @bots_message("%s can not be greather than vector size, using %d as a parameter.\n", DESC_ARG_CUTOFF_1, bots_arg_size)
        global bots_app_cutoff_value_1 = bots_arg_size
    end
    if bots_app_cutoff_value_2 > bots_arg_size
        @bots_message("%s can not be greather than vector size, using %d as a parameter.\n", DESC_ARG_CUTOFF_2, bots_arg_size)
        global bots_app_cutoff_value_2 = bots_arg_size
    end
    if bots_app_cutoff_value_2 > bots_app_cutoff_value_1
        @bots_message("%s can not be greather than %s, using %d as a parameter.\n",
                      DESC_ARG_CUTOFF_2, DESC_ARG_CUTOFF_1, bots_app_cutoff_value_1)
        global bots_app_cutoff_value_2 = bots_app_cutoff_value_1
    end
    global array = Vector{ELM}(undef, bots_arg_size)
    global tmp = Vector{ELM}(undef, bots_arg_size)
    fill_array(array)
    scramble_array(array)
end

function sort_par()
    @bots_message("Computing multisort algorithm (n=%d) ", bots_arg_size)
    @pragma "omp parallel" begin
        @pragma "omp single nowait" begin
            @pragma "omp task untied" cilksort_par(array, 1, tmp, 1, bots_arg_size)
        end
    end
    @bots_message(" completed!\n")
end

function sort_verify()
    success = true
    for i in 0:bots_arg_size-1
        @inbounds array[i+1] != i && (success = false)
    end
    return success ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL
end

main(args) = bots_main(args; name = "Sort",
    parameters = () -> "N=$bots_arg_size:Q=$bots_app_cutoff_value_1:I=$bots_app_cutoff_value_2:M=$bots_app_cutoff_value",
    arg_size = (32 * 1024 * 1024, DESC_ARG_SIZE),
    app_cutoff = (2 * 1024, DESC_ARG_CUTOFF),
    app_cutoff_1 = (2 * 1024, DESC_ARG_CUTOFF_1),
    app_cutoff_2 = (20, DESC_ARG_CUTOFF_2),
    app_init = sort_init,
    kernel = sort_par,
    check = sort_verify)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
