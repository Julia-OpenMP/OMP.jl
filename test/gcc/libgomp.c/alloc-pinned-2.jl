# Translated to Julia from libgomp/testsuite/libgomp.c/alloc-pinned-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test that pinned memory works (pool_size code path).
using OMP, Test

const PAGE_SIZE = ccall(:getpagesize, Cint, ())

struct rlimit
    rlim_cur::Culong
    rlim_max::Culong
end
const RLIMIT_MEMLOCK = 8

function CHECK_SIZE(SIZE)
    limit = Ref{rlimit}()
    if ccall(:getrlimit, Cint, (Cint, Ptr{rlimit}), RLIMIT_MEMLOCK, limit) != 0 ||
       limit[].rlim_cur <= SIZE
        println(stderr, "insufficient lockable memory; please increase ulimit")
        @test false
    end
end

function get_pinned_mem()
    open("/proc/$(getpid())/status") do proc
        for buf in eachline(proc)
            m = match(r"^VmLck:\s*(\d+)", buf)
            m === nothing || return parse(Cint, m[1])
        end
        @test false
    end
end

verify0(p, s) = @test all(==(0), unsafe_wrap(Array, Ptr{Cchar}(p), s))

function main()
    # Allocate at least a page each time, allowing space for overhead,
    # but stay within the ulimit.
    SIZE = PAGE_SIZE - 128
    CHECK_SIZE(SIZE * 5)  # This is intended to help diagnose failures

    traits = [omp_alloctrait_t(omp_atk_pinned, 1),
              omp_alloctrait_t(omp_atk_pool_size, SIZE * 8)]
    allocator = omp_init_allocator(omp_default_mem_space, 2, traits)

    # Sanity check
    @test get_pinned_mem() == 0

    p = omp_alloc(SIZE, allocator)
    @test p != C_NULL

    amount = get_pinned_mem()
    @test amount != 0

    p = omp_realloc(p, SIZE * 2, allocator, allocator)
    @test p != C_NULL

    amount2 = get_pinned_mem()
    @test amount2 > amount

    # SIZE*2 ensures that it doesn't slot into the space possibly
    # vacated by realloc.
    p = omp_calloc(1, SIZE * 2, allocator)
    @test p != C_NULL

    @test get_pinned_mem() > amount2

    verify0(p, SIZE * 2)

    return 0
end

main()
