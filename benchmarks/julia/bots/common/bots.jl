# Driver of the BOTS ports (common/bots_main.c, bots_common.c): an app includes this file
# and calls `bots_main(args; name, kernel, ...)`.
using OMP, Printf

"Task cut-off of the build, as BOTS's binary flavours (`-x` sets its value)."
const BOTS_CUTOFF = Symbol(get(ENV, "BOTS_CUTOFF", "none"))
BOTS_CUTOFF in (:none, :manual, :if, :final) || error("BOTS_CUTOFF must be none, manual, if or final")

const BOTS_RESULT_NA = 0
const BOTS_RESULT_SUCCESSFUL = 1
const BOTS_RESULT_UNSUCCESSFUL = 2
const BOTS_RESULT_NOT_REQUESTED = 3

const BOTS_VERBOSE_NONE = 0
const BOTS_VERBOSE_DEFAULT = 1
const BOTS_VERBOSE_DEBUG = 2

const BOTS_ERROR = 0
const BOTS_ERROR_NOT_ENOUGH_MEMORY = 1
const BOTS_ERROR_UNRECOGNIZED_PARAMETER = 2
const BOTS_WARNING = 0

global bots_sequential_flag::Bool = false
global bots_check_flag::Bool = false
global bots_verbose_mode::Int = BOTS_VERBOSE_DEFAULT
global bots_result::Int = BOTS_RESULT_NOT_REQUESTED
global bots_output_format::Int = 1
global bots_print_header::Bool = false
global bots_exec_message::String = ""
global bots_time_program::Float64 = 0.0
global bots_time_sequential::Float64 = 0.0
global bots_number_of_tasks::UInt64 = 0

global bots_arg_size::Int = 0
global bots_arg_size_1::Int = 0
global bots_arg_size_2::Int = 0
global bots_arg_repetitions::Int = 0
global bots_arg_file::String = ""
global bots_arg_block::Int = 0
global bots_cutoff_value::Int = 0
global bots_app_cutoff_value::Int = 0
global bots_app_cutoff_value_1::Int = 0
global bots_app_cutoff_value_2::Int = 0

macro bots_message(fmt, args...)
    esc(:(bots_verbose_mode >= BOTS_VERBOSE_DEFAULT && @printf($fmt, $(args...))))
end

# BOTS_DEBUG builds only
macro bots_debug(fmt, args...)
    nothing
end

function bots_error(error::Integer, message = nothing)
    msg = message !== nothing ? message :
          error == BOTS_ERROR ? "Unspecified error." :
          error == BOTS_ERROR_NOT_ENOUGH_MEMORY ? "Not enough memory." :
          error == BOTS_ERROR_UNRECOGNIZED_PARAMETER ? "Unrecognized parameter." : "Invalid error code."
    println(stderr, "Error ($error): $msg")
    exit(100 + error)
end

function bots_warning(warning::Integer, message = nothing)
    msg = message !== nothing ? message : warning == BOTS_WARNING ? "Unspecified warning." : "Invalid warning code."
    println(stderr, "Warning ($warning): $msg")
end

bots_usecs() = time_ns() ÷ 1000

"""
    bots_main(args; name, kernel, ...)

Runs a BOTS app as `main()` of bots_main.c. Each `(default, description)` keyword enables
its command-line option (`arg_size`: `-n`, `arg_size_1`: `-m`, `arg_size_2`: `-l`,
`arg_repetitions`: `-r`, `arg_block`: `-b`, `app_cutoff`: `-y`, `app_cutoff_1`: `-a`,
`app_cutoff_2`: `-b`); `arg_file` (a description) enables `-f`. `kernel` and `kernel_seq`
return their time in seconds when `self_timing`.
"""
function bots_main(args::Vector{String}; name::String, kernel::Function,
                   parameters::Function = () -> "",
                   kernel_seq = nothing, check = nothing,
                   app_init::Function = () -> nothing, app_fini::Function = () -> nothing,
                   kernel_init::Function = () -> nothing, kernel_fini::Function = () -> nothing,
                   seq_init::Function = () -> nothing, seq_fini::Function = () -> nothing,
                   self_timing::Bool = false, check_uses_seq_result::Bool = false,
                   cutoff_default::Int = 0,
                   arg_size = nothing, arg_size_1 = nothing, arg_size_2 = nothing,
                   arg_repetitions = nothing, arg_block = nothing, arg_file = nothing,
                   app_cutoff = nothing, app_cutoff_1 = nothing, app_cutoff_2 = nothing)
    global bots_arg_size = arg_size === nothing ? 0 : arg_size[1]
    global bots_arg_size_1 = arg_size_1 === nothing ? 0 : arg_size_1[1]
    global bots_arg_size_2 = arg_size_2 === nothing ? 0 : arg_size_2[1]
    global bots_arg_repetitions = arg_repetitions === nothing ? 0 : arg_repetitions[1]
    global bots_arg_block = arg_block === nothing ? 0 : arg_block[1]
    global bots_app_cutoff_value = app_cutoff === nothing ? 0 : app_cutoff[1]
    global bots_app_cutoff_value_1 = app_cutoff_1 === nothing ? 0 : app_cutoff_1[1]
    global bots_app_cutoff_value_2 = app_cutoff_2 === nothing ? 0 : app_cutoff_2[1]
    global bots_cutoff_value = cutoff_default

    options = Dict{String,Tuple{String,Function}}()
    opt!(flag, desc, set) = (options[flag] = (desc, set))
    arg_size === nothing || opt!("-n", "-n <size>  : $(arg_size[2])", v -> global bots_arg_size = parse(Int, v))
    arg_size_1 === nothing || opt!("-m", "-m <size>  : $(arg_size_1[2])", v -> global bots_arg_size_1 = parse(Int, v))
    arg_size_2 === nothing || opt!("-l", "-l <size>  : $(arg_size_2[2])", v -> global bots_arg_size_2 = parse(Int, v))
    arg_repetitions === nothing ||
        opt!("-r", "-r <value> : $(arg_repetitions[2])", v -> global bots_arg_repetitions = parse(Int, v))
    arg_block === nothing || opt!("-b", "-b <value> : $(arg_block[2])", v -> global bots_arg_block = parse(Int, v))
    arg_file === nothing || opt!("-f", "-f <file>  : $arg_file", v -> global bots_arg_file = v)
    BOTS_CUTOFF === :none ||
        opt!("-x", "-x <value> : OpenMP tasks cut-off value (default=$cutoff_default)", v -> global bots_cutoff_value = parse(Int, v))
    app_cutoff === nothing ||
        opt!("-y", "-y <value> : $(app_cutoff[2]) (default=$(app_cutoff[1]))", v -> global bots_app_cutoff_value = parse(Int, v))
    app_cutoff_1 === nothing ||
        opt!("-a", "-a <value> : $(app_cutoff_1[2]) (default=$(app_cutoff_1[1]))", v -> global bots_app_cutoff_value_1 = parse(Int, v))
    app_cutoff_2 === nothing ||
        opt!("-b", "-b <value> : $(app_cutoff_2[2]) (default=$(app_cutoff_2[1]))", v -> global bots_app_cutoff_value_2 = parse(Int, v))
    opt!("-e", "-e <str>   : Include 'str' execution message.", v -> global bots_exec_message = v)
    opt!("-v", "-v <level> : Set verbose level (default = 1): 0 none, 1 default, 2 debug.", v -> global bots_verbose_mode = parse(Int, v))
    opt!("-o", "-o <value> : Set output format mode (default = 1): 0 none, 1 detailed list, 2 detailed row, 3 abridged list, 4 abridged row.",
         v -> global bots_output_format = parse(Int, v))

    usage() = begin
        println(stderr, "\nUsage: $(basename(PROGRAM_FILE)) -[options]\n\nWhere options are:")
        foreach(((_, (d, _)),) -> println(stderr, "  ", d), sort(collect(options)))
        println(stderr, "  -z         : Print row header (if output format is a row variant).")
        kernel_seq === nothing || println(stderr, "  -s         : Run sequential version.")
        println(stderr, "  -c         : Check mode ON", check_uses_seq_result ? " (implies running sequential version)." : ".")
        println(stderr, "  -h         : Print program's usage (this help).\n")
    end
    i = 1
    while i <= length(args)
        a = args[i]
        if a == "-h"
            usage(); exit(100)
        elseif a == "-c"
            global bots_check_flag = true
        elseif a == "-s" && kernel_seq !== nothing
            global bots_sequential_flag = true
        elseif a == "-z"
            global bots_print_header = true
        elseif haskey(options, a)
            i == length(args) && (usage(); exit(100))
            i += 1
            options[a][2](args[i])
        else
            println(stderr, "Error: Unrecognized parameter.")
            usage(); exit(100)
        end
        i += 1
    end
    exec_date = Libc.strftime("%Y/%m/%d;%H:%M", time())

    app_init()
    if kernel_seq !== nothing && (bots_sequential_flag || (check_uses_seq_result && bots_check_flag))
        global bots_sequential_flag = true
        seq_init()
        t = bots_usecs()
        r = kernel_seq()
        global bots_time_sequential = self_timing ? r : (bots_usecs() - t) / 1e6
        seq_fini()
    end
    kernel_init()
    t = bots_usecs()
    r = kernel()
    global bots_time_program = self_timing ? r : (bots_usecs() - t) / 1e6
    kernel_fini()
    if check !== nothing && bots_check_flag
        global bots_result = check()
    end
    app_fini()

    cutoff = BOTS_CUTOFF === :none ? "none" :
             BOTS_CUTOFF === :if ? "pragma-if ($bots_cutoff_value)" : "$BOTS_CUTOFF ($bots_cutoff_value)"
    bots_print_results(name, parameters(), cutoff, exec_date)
end

function bots_print_results(name, parameters, cutoff, exec_date)
    result = get(Dict(BOTS_RESULT_NA => "n/a", BOTS_RESULT_SUCCESSFUL => "successful",
                      BOTS_RESULT_UNSUCCESSFUL => "UNSUCCESSFUL", BOTS_RESULT_NOT_REQUESTED => "Not requested"),
                 bots_result, "error")
    model = "OpenMP (using tasks)"
    resources = string(omp_get_max_threads())
    time_program = @sprintf("%f", bots_time_program)
    time_seq = bots_sequential_flag ? @sprintf("%f", bots_time_sequential) : "n/a"
    speed_up = bots_sequential_flag ? @sprintf("%3.2f", bots_time_sequential / bots_time_program) : "n/a"
    ntasks = @sprintf("%3.2f", Float32(bots_number_of_tasks))
    ntasks_per_s = @sprintf("%3.2f", Float32(bots_number_of_tasks) / bots_time_program)
    architecture = "$(Sys.KERNEL)-$(Sys.ARCH);$(Sys.CPU_THREADS)"
    load_avg = isfile("/proc/loadavg") ? join(split(read("/proc/loadavg", String))[1:3], ";") : ";;"
    compiler = "julia $(VERSION)"

    if bots_print_header
        bots_output_format == 2 && println("Benchmark;Parameters;Model;Cutoff;Resources;Result;Time;Sequential;Speed-up;",
                                           "Nodes;Nodes/Sec;Exec Date;Exec Time;Exec Message;Architecture;Processors;",
                                           "Load Avg-1;Load Avg-5;Load Avg-15;Comp Date;Comp Time;Comp Message;CC;CFLAGS;LD;LDFLAGS")
        bots_output_format == 4 && println("Benchmark;Parameters;Model;Cutoff;Resources;Result;Time;Sequential;Speed-up;Nodes;Nodes/Sec;")
    end
    if bots_output_format in (1, 3)
        println()
        println("Program             = $name")
        println("Parameters          = $parameters")
        println("Model               = $model")
        println("Embedded cut-off    = $cutoff")
        println("# of Threads        = $resources")
        println("Verification        = $result")
        println("Time Program        = $time_program seconds")
        if bots_sequential_flag
            println("Time Sequential     = $time_seq seconds")
            println("Speed-up            = $speed_up")
        end
        if bots_number_of_tasks > 0
            println("Nodes               = $ntasks")
            println("Nodes/Sec           = $ntasks_per_s")
        end
        if bots_output_format == 1
            println("Execution Date      = $exec_date")
            println("Execution Message   = $bots_exec_message")
            println("Architecture        = $architecture")
            println("Load Avg [1:5:15]   = $load_avg")
            println("Compiler            = $compiler")
        end
    elseif bots_output_format in (2, 4)
        print("$name;$parameters;$model;$cutoff;$resources;$result;$time_program;$time_seq;$speed_up;$ntasks;$ntasks_per_s;")
        bots_output_format == 2 && print("$exec_date;$bots_exec_message;$architecture;$load_avg;;;$compiler;;;")
        println()
    end
    flush(stdout)
end
