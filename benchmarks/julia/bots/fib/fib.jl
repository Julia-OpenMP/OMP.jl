# BOTS fib (omp-tasks/fib/fib.c)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

const FIB_RESULTS = Int64[0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377, 610, 987, 1597,
    2584, 4181, 6765, 10946, 17711, 28657, 46368, 75025, 121393, 196418, 317811, 514229, 832040,
    1346269, 2178309, 3524578, 5702887, 9227465, 14930352, 24157817, 39088169, 63245986, 102334155]

function fib_seq(n::Int)::Int64
    n < 2 && return n
    x = fib_seq(n - 1)
    y = fib_seq(n - 2)
    return x + y
end

@static if BOTS_CUTOFF === :if
    function fib(n::Int, d::Int)::Int64
        n < 2 && return n
        local x::Int64, y::Int64
        @pragma "omp task untied shared(x) firstprivate(n) if(d < bots_cutoff_value)" begin
            x = fib(n - 1, d + 1)
        end
        @pragma "omp task untied shared(y) firstprivate(n) if(d < bots_cutoff_value)" begin
            y = fib(n - 2, d + 1)
        end
        @pragma "omp taskwait"
        return x + y
    end
elseif BOTS_CUTOFF === :final
    function fib(n::Int, d::Int)::Int64
        n < 2 && return n
        local x::Int64, y::Int64
        @pragma "omp task untied shared(x) firstprivate(n) final(d + 1 >= bots_cutoff_value) mergeable" begin
            x = fib(n - 1, d + 1)
        end
        @pragma "omp task untied shared(y) firstprivate(n) final(d + 1 >= bots_cutoff_value) mergeable" begin
            y = fib(n - 2, d + 1)
        end
        @pragma "omp taskwait"
        return x + y
    end
elseif BOTS_CUTOFF === :manual
    function fib(n::Int, d::Int)::Int64
        n < 2 && return n
        local x::Int64, y::Int64
        if d < bots_cutoff_value
            @pragma "omp task untied shared(x) firstprivate(n)" begin
                x = fib(n - 1, d + 1)
            end
            @pragma "omp task untied shared(y) firstprivate(n)" begin
                y = fib(n - 2, d + 1)
            end
            @pragma "omp taskwait"
        else
            x = fib_seq(n - 1)
            y = fib_seq(n - 2)
        end
        return x + y
    end
else
    function fib(n::Int, d::Int)::Int64
        n < 2 && return n
        local x::Int64, y::Int64
        @pragma "omp task untied shared(x) firstprivate(n)" begin
            x = fib(n - 1, d)
        end
        @pragma "omp task untied shared(y) firstprivate(n)" begin
            y = fib(n - 2, d)
        end
        @pragma "omp taskwait"
        return x + y
    end
end

global par_res::Int64 = 0
global seq_res::Int64 = 0

function fib0(n::Int)
    local res::Int64
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            res = fib(n, 0)
        end
    end
    global par_res = res
    @bots_message("Fibonacci result for %d is %d\n", n, par_res)
end

function fib0_seq(n::Int)
    global seq_res = fib_seq(n)
    @bots_message("Fibonacci result for %d is %d\n", n, seq_res)
end

fib_verify_value(n::Int)::Int64 = n < length(FIB_RESULTS) ? FIB_RESULTS[n+1] : fib_verify_value(n - 1) + fib_verify_value(n - 2)

function fib_verify(n::Int)
    bots_sequential_flag || (global seq_res = fib_verify_value(n))
    return par_res == seq_res ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL
end

main(args) = bots_main(args; name = "Fibonacci",
    parameters = () -> "N=$bots_arg_size",
    arg_size = (10, "Number to compute"),
    cutoff_default = 10,
    kernel = () -> fib0(bots_arg_size),
    kernel_seq = () -> fib0_seq(bots_arg_size),
    check = () -> fib_verify(bots_arg_size))

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
