# PolyBench utilities: port of parallel-for/polybench/polybench-code/utilities/polybench.{c,h} (LicenseRef-OSU-PolyBench)
# A kernel includes this file, selects its sizes with `polybench_dataset` and its element type
# with `polybench_data_type`. C arrays `A[i][j]` (NI x NJ) are `A[j+1, i+1]` of NJ x NI Arrays.
using OMP, Printf

"Dataset of the build (C: -D<POLYBENCH_DATASET>_DATASET)."
const POLYBENCH_DATASET = Symbol(get(ENV, "POLYBENCH_DATASET", "LARGE"))
const POLYBENCH_DATASETS = (:MINI, :SMALL, :MEDIUM, :LARGE, :EXTRALARGE)
POLYBENCH_DATASET in POLYBENCH_DATASETS || error("POLYBENCH_DATASET must be MINI, SMALL, MEDIUM, LARGE or EXTRALARGE")

"Element type of the build (C: -DDATA_TYPE_IS_<POLYBENCH_DATA_TYPE>), empty for the kernel's default."
const POLYBENCH_DATA_TYPE = Symbol(get(ENV, "POLYBENCH_DATA_TYPE", ""))
POLYBENCH_DATA_TYPE in (Symbol(""), :INT, :FLOAT, :DOUBLE) || error("POLYBENCH_DATA_TYPE must be INT, FLOAT or DOUBLE")

const POLYBENCH_TIME = get(ENV, "POLYBENCH_TIME", "1") == "1"
const POLYBENCH_DUMP_ARRAYS = get(ENV, "POLYBENCH_DUMP_ARRAYS", "0") == "1"
const POLYBENCH_CACHE_SIZE_KB = 32770

"The one of `sizes` (MINI, SMALL, MEDIUM, LARGE, EXTRALARGE) of the selected dataset."
polybench_dataset(sizes...) = sizes[findfirst(==(POLYBENCH_DATASET), POLYBENCH_DATASETS)]

function polybench_data_type(default::Symbol)
    t = POLYBENCH_DATA_TYPE === Symbol("") ? default : POLYBENCH_DATA_TYPE
    return t === :INT ? Cint : t === :FLOAT ? Float32 : Float64
end

global polybench_t_start::Float64 = 0.0
global polybench_t_end::Float64 = 0.0

rtclock() = time()  # gettimeofday

function polybench_flush_cache()
    cs = POLYBENCH_CACHE_SIZE_KB * 1024 ÷ sizeof(Float64)
    flush = zeros(Float64, cs)
    tmp = 0.0
    @pragma "omp parallel for reduction(+: tmp) private(i)" for i in 1:cs
        @inbounds tmp += flush[i]
    end
    @assert tmp <= 10.0
end

polybench_prepare_instruments() = polybench_flush_cache()

function polybench_timer_start()
    polybench_prepare_instruments()
    global polybench_t_start = rtclock()
    return
end

function polybench_timer_stop()
    global polybench_t_end = rtclock()
    return
end

polybench_timer_print() = @printf("%0.6f\n", polybench_t_end - polybench_t_start)

polybench_start_instruments() = (POLYBENCH_TIME && polybench_timer_start(); nothing)
polybench_stop_instruments() = (POLYBENCH_TIME && polybench_timer_stop(); nothing)
polybench_print_instruments() = (POLYBENCH_TIME && polybench_timer_print(); nothing)

"`kernel(args...)` between the instruments, compiled before the timer starts."
function polybench_timed(kernel::F, args...) where {F}
    precompile(kernel, typeof.(args))
    polybench_start_instruments()
    kernel(args...)
    polybench_stop_instruments()
    polybench_print_instruments()
    return
end

# C: POLYBENCH_DUMP_TARGET (stderr), buffered and written out at the end of each array
const POLYBENCH_DUMP_TARGET = IOBuffer()
polybench_dump_flush() = (write(stderr, take!(POLYBENCH_DUMP_TARGET)); nothing)
polybench_dump_start() = (print(POLYBENCH_DUMP_TARGET, "==BEGIN DUMP_ARRAYS==\n"); nothing)
polybench_dump_finish() = (print(POLYBENCH_DUMP_TARGET, "==END   DUMP_ARRAYS==\n"); polybench_dump_flush())
polybench_dump_begin(s) = (print(POLYBENCH_DUMP_TARGET, "begin dump: ", s); nothing)
polybench_dump_end(s) = (print(POLYBENCH_DUMP_TARGET, "\nend   dump: ", s, "\n"); polybench_dump_flush())
polybench_dump_newline() = (print(POLYBENCH_DUMP_TARGET, "\n"); nothing)

# C: fprintf(POLYBENCH_DUMP_TARGET, DATA_PRINTF_MODIFIER, x)
polybench_dump_value(x::Integer) = @printf(POLYBENCH_DUMP_TARGET, "%d ", x)
polybench_dump_value(x::AbstractFloat) = @printf(POLYBENCH_DUMP_TARGET, "%0.2f ", x)
