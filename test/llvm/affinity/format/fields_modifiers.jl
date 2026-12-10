# Translated to Julia from openmp/runtime/test/affinity/format/fields_modifiers.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# check() in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
check(condition) = (condition || Threads.atomic_add!(failures, 1); nothing)

const BUFFER_SIZE = 1024

buf::Vector{UInt8} = zeros(UInt8, BUFFER_SIZE)
@pragma "omp threadprivate(buf)"

function get_string(check_needed)
    needed = GC.@preserve buf omp_capture_affinity(pointer(buf), BUFFER_SIZE, C_NULL)
    check(needed < BUFFER_SIZE)
    if check_needed != 0
        check(needed == check_needed)
    end
    return buf
end

function check_thread_num_padded_rjustified()
    formats = ["%0.8{thread_num}", "%0.8n"]
    for i in 0:length(formats)-1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            tid = omp_get_thread_num()
            ctid = UInt8('0' + tid)
            s = get_string(8)
            j = 0
            while j < 7
                check(s[j+1] == UInt8('0'))
                j += 1
            end
            check(s[j+1] == ctid)
        end
    end
end

function check_thread_num_rjustified()
    formats = ["%.12{thread_num}", "%.12n"]
    for i in 0:length(formats)-1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            tid = omp_get_thread_num()
            ctid = UInt8('0' + tid)
            s = get_string(12)
            j = 0
            while j < 11
                check(s[j+1] == UInt8(' '))
                j += 1
            end
            check(s[j+1] == ctid)
        end
    end
end

function check_thread_num_ljustified()
    formats = ["%5{thread_num}", "%5n"]
    for i in 0:length(formats)-1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            tid = omp_get_thread_num()
            ctid = UInt8('0' + tid)
            s = get_string(5)
            check(s[1] == ctid)
            for j in 1:4
                check(s[j+1] == UInt8(' '))
            end
        end
    end
end

function check_thread_num_padded_ljustified()
    formats = ["%018{thread_num}", "%018n"]
    for i in 0:length(formats)-1
        omp_set_affinity_format(formats[i+1])
        @pragma "omp parallel num_threads(8)" begin
            tid = omp_get_thread_num()
            ctid = UInt8('0' + tid)
            s = get_string(18)
            check(s[1] == ctid)
            for j in 1:17
                check(s[j+1] == UInt8(' '))
            end
        end
    end
end

function main()
    check_thread_num_ljustified()
    check_thread_num_rjustified()
    check_thread_num_padded_ljustified()
    check_thread_num_padded_rjustified()
    return 0
end

main()
@test failures[] == 0
