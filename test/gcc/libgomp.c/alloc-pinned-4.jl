# Translated to Julia from libgomp/testsuite/libgomp.c/alloc-pinned-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test that pinned memory fails correctly, pool_size code path.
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
               omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb),
               omp_alloctrait_t(omp_atk_pool_size, SIZE * 8)]
    allocator1 = omp_init_allocator(omp_default_mem_space, 3, traits1)

    # Pinned memory, plain memory fallback.
    traits2 = [omp_alloctrait_t(omp_atk_pinned, 1),
               omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb),
               omp_alloctrait_t(omp_atk_pool_size, SIZE * 8)]
    allocator2 = omp_init_allocator(omp_default_mem_space, 3, traits2)

    # Ensure that the limit is smaller than the allocation.
    set_pin_limit(PIN_LIMIT)

    # Sanity check
    @test get_pinned_mem() == 0

    p = omp_alloc(SIZE, allocator1)
    # Should fail
    @test p == C_NULL

    p = omp_calloc(1, SIZE, allocator1)
    # Should fail
    @test p == C_NULL

    # Should fall back
    p = omp_alloc(SIZE, allocator2)
    @test p != C_NULL

    # Should fall back
    p = omp_calloc(1, SIZE, allocator2)
    @test p != C_NULL
    verify0(p, SIZE)

    notpinned = omp_alloc(SIZE, omp_default_mem_alloc)
    p = omp_realloc(notpinned, SIZE, allocator1, omp_default_mem_alloc)
    # Should fail to realloc
    @test notpinned != C_NULL && p == C_NULL

    p = omp_realloc(notpinned, SIZE, allocator2, omp_default_mem_alloc)
    # Should fall back to no realloc needed
    @test p == notpinned

    # No memory should have been pinned
    amount = get_pinned_mem()
    @test amount == 0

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
