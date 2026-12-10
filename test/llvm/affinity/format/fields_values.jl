# Translated to Julia from openmp/runtime/test/affinity/format/fields_values.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# check() in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
check(condition) = (condition || Threads.atomic_add!(failures, 1); nothing)

str(s::Vector{UInt8}) = GC.@preserve s unsafe_string(pointer(s))
streqls(s1, s2) = s1 == s2

const BUFFER_SIZE = 256

function get_integer()
    buf = zeros(UInt8, BUFFER_SIZE)
    needed = GC.@preserve buf omp_capture_affinity(pointer(buf), BUFFER_SIZE, C_NULL)
    check(needed < BUFFER_SIZE)
    retval = tryparse(Int, str(buf))
    check(retval !== nothing)
    return retval
end

function get_string()
    buf = zeros(UInt8, BUFFER_SIZE)
    needed = GC.@preserve buf omp_capture_affinity(pointer(buf), BUFFER_SIZE, C_NULL)
    check(needed < BUFFER_SIZE)
    return str(buf)
end

function check_integer(formats, func)
    for i in 0:1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            check(get_integer() == func())
            @pragma "omp parallel num_threads(3)" begin
                check(get_integer() == func())
            end
            check(get_integer() == func())
        end
    end
end

function check_nesting_level()
    # Check %{nesting_level} and %L
    formats = ["%{nesting_level}", "%L"]
    check_integer(formats, omp_get_level)
end

function check_thread_num()
    # Check %{thread_num} and %n
    formats = ["%{thread_num}", "%n"]
    check_integer(formats, omp_get_thread_num)
end

function check_num_threads()
    # Check %{num_threads} and %N
    formats = ["%{num_threads}", "%N"]
    check_integer(formats, omp_get_num_threads)
end

ancestor_helper() = omp_get_ancestor_thread_num(omp_get_level() - 1)

function check_ancestor_tnum()
    # Check %{ancestor_tnum} and %a
    formats = ["%{ancestor_tnum}", "%a"]
    check_integer(formats, ancestor_helper)
end

my_get_pid() = Int(getpid())

function check_process_id()
    # Check %{process_id} and %P
    formats = ["%{process_id}", "%P"]
    check_integer(formats, my_get_pid)
end

function check_host()
    formats = ["%{host}", "%H"]
    hostname = gethostname()
    for i in 0:1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            host = get_string()
            check(streqls(host, hostname))
        end
    end
end

function check_undefined()
    formats = ["%{foobar}", "%X"]
    for i in 0:1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            undef = get_string()
            check(streqls(undef, "undefined"))
        end
    end
end

function main()
    # omp_set_nested(1), removed in OpenMP 6.0
    omp_set_max_active_levels(omp_get_supported_active_levels())
    check_nesting_level()
    check_num_threads()
    check_ancestor_tnum()
    check_process_id()
    check_host()
    check_undefined()
    return 0
end

main()
@test failures[] == 0
