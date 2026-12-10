# Translated to Julia from openmp/runtime/test/affinity/format/api.c of the LLVM Project.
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

    omp_set_affinity_format("0123456789")

    needed = GC.@preserve buf omp_get_affinity_format(pointer(buf), BUFFER_SIZE)
    check(streqls(buf, "0123456789"))
    check(needed == 10)

    # Check that it is truncated properly
    GC.@preserve buf omp_get_affinity_format(pointer(buf), 5)
    check(streqls(buf, "0123"))

    @pragma "omp parallel" begin
        my_buf = zeros(UInt8, 512)
        local needed = GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 512, C_NULL)
        check(streqls(my_buf, "0123456789"))
        check(needed == 10)
        # Check that it is truncated properly
        GC.@preserve my_buf omp_capture_affinity(pointer(my_buf), 5, C_NULL)
        check(streqls(my_buf, "0123"))
    end

    @pragma "omp parallel num_threads(4)" begin
        omp_display_affinity(C_NULL)
    end

    return 0
end

main()
@test failures[] == 0
