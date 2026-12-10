# Translated to Julia from libgomp/testsuite/libgomp.c/alloc-pinned-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test that pinned memory fails correctly.
using OMP, Test

const PAGE_SIZE = ccall(:getpagesize, Cint, ())

struct rlimit
    rlim_cur::Culong
    rlim_max::Culong
end
const RLIMIT_MEMLOCK = 8

function get_pinned_mem()
    open("/proc/$(getpid())/status") do proc
        for buf in eachline(proc)
            m = match(r"^VmLck:\s*(\d+)", buf)
            m === nothing || return parse(Cint, m[1])
        end
        @test false
    end
end

function set_pin_limit(size)
    limit = Ref{rlimit}()
    @test ccall(:getrlimit, Cint, (Cint, Ptr{rlimit}), RLIMIT_MEMLOCK, limit) == 0
    limit[] = rlimit(limit[].rlim_max < size ? limit[].rlim_max : size, limit[].rlim_max)
    @test ccall(:setrlimit, Cint, (Cint, Ptr{rlimit}), RLIMIT_MEMLOCK, limit) == 0
end

verify0(p, s) = @test all(==(0), unsafe_wrap(Array, Ptr{Cchar}(p), s))

function main()
    # This needs to be large enough to cover multiple pages.
    SIZE = PAGE_SIZE * 4
    PIN_LIMIT = PAGE_SIZE * 2

    # Pinned memory, no fallback.
    traits1 = [omp_alloctrait_t(omp_atk_pinned, 1),
               omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)]
    allocator1 = omp_init_allocator(omp_default_mem_space, 2, traits1)

    # Pinned memory, plain memory fallback.
    traits2 = [omp_alloctrait_t(omp_atk_pinned, 1),
               omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb)]
    allocator2 = omp_init_allocator(omp_default_mem_space, 2, traits2)

    # Ensure that the limit is smaller than the allocation.
    set_pin_limit(PIN_LIMIT)

    # Sanity check
    @test get_pinned_mem() == 0

    p1 = omp_alloc(SIZE, allocator1)
    # Should fail
    @test p1 == C_NULL

    p2 = omp_calloc(1, SIZE, allocator1)
    # Should fail
    @test p2 == C_NULL

    p3 = omp_alloc(SIZE, allocator2)
    @test p3 != C_NULL

    # Should fall back
    p4 = omp_calloc(1, SIZE, allocator2)
    @test p4 != C_NULL
    verify0(p4, SIZE)

    notpinned = omp_alloc(SIZE, omp_default_mem_alloc)
    p5 = omp_realloc(notpinned, SIZE, allocator1, omp_default_mem_alloc)
    # Should fail to realloc
    @test notpinned != C_NULL && p5 == C_NULL

    p6 = omp_realloc(notpinned, SIZE, allocator2, omp_default_mem_alloc)
    # Should fall back to no realloc needed
    @test p6 == notpinned

    # No memory should have been pinned
    amount = get_pinned_mem()
    @test amount == 0

    # Ensure free works correctly
    p1 != C_NULL && omp_free(p1, allocator1)
    p2 != C_NULL && omp_free(p2, allocator1)
    p3 != C_NULL && omp_free(p3, allocator2)
    p4 != C_NULL && omp_free(p4, allocator2)
    # p5 and notpinned have been reallocated
    p6 != C_NULL && omp_free(p6, omp_default_mem_alloc)

    return 0
end

# the memlock limit is per process: restore it for the tests run after this one
let old = Ref{rlimit}()
    ccall(:getrlimit, Cint, (Cint, Ptr{rlimit}), RLIMIT_MEMLOCK, old)
    try
        main()
    finally
        ccall(:setrlimit, Cint, (Cint, Ptr{rlimit}), RLIMIT_MEMLOCK, old)
    end
end
