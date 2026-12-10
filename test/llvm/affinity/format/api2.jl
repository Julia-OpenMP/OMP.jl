# Translated to Julia from openmp/runtime/test/affinity/format/api2.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# check() in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
check(condition) = (condition || Threads.atomic_add!(failures, 1); nothing)

str(s::Vector{UInt8}) = GC.@preserve s unsafe_string(pointer(s))
streqls(s1, s2) = str(s1) == s2

const BUFFER_SIZE = 1024

function main()
    buf = zeros(UInt8, BUFFER_SIZE)
    format = "tl:%L tn:%n nt:%N an:%a"
    second_format = "nesting_level:%{nesting_level} thread_num:%{thread_num} num_threads:%{num_threads} ancestor_tnum:%{ancestor_tnum}"

    length = sizeof(format)
    omp_set_affinity_format(format)

    needed = GC.@preserve buf omp_get_affinity_format(pointer(buf), BUFFER_SIZE)
    check(streqls(buf, format))
    check(needed == length)

    # Check that it is truncated properly
    GC.@preserve buf omp_get_affinity_format(pointer(buf), 5)
    check(streqls(buf, "tl:%"))

    @pragma "omp parallel" begin
        my_buf = zeros(UInt8, 512)
        tl = omp_get_level()
        tn = omp_get_thread_num()
        nt = omp_get_num_threads()
        an = omp_get_ancestor_thread_num(omp_get_level() - 1)
        local needed = GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 512, C_NULL)
        supposed = "tl:$tl tn:$tn nt:$nt an:$an"
        needed2 = sizeof(supposed)
        check(streqls(my_buf, supposed))
        check(needed == needed2)
        # Check that it is truncated properly
        supposed = supposed[1:4]
        GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 5, C_NULL)
        check(streqls(my_buf, supposed))

        needed = GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 512, second_format)
        supposed = "nesting_level:$tl thread_num:$tn num_threads:$nt ancestor_tnum:$an"
        needed2 = sizeof(supposed)
        check(streqls(my_buf, supposed))
        check(needed == needed2)

        # Check that it is truncated properly
        supposed = supposed[1:25]
        GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 26, second_format)
        check(streqls(my_buf, supposed))
    end

    @pragma "omp parallel num_threads(4)" begin
        omp_display_affinity(C_NULL)
        omp_display_affinity(second_format)
    end

    return 0
end

main()
@test failures[] == 0
