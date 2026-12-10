# Translated to Julia from libgomp/testsuite/libgomp.c/alloc-pinned-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test that pinned memory works for small allocations.
using OMP, Test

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
    # Choose a small size where all our allocations fit on one page.
    SIZE = 10
    CHECK_SIZE(SIZE * 4)

    traits = [omp_alloctrait_t(omp_atk_pinned, 1)]
    allocator = omp_init_allocator(omp_default_mem_space, 1, traits)

    # Sanity check
    @test get_pinned_mem() == 0

    p = omp_alloc(SIZE, allocator)
    @test p != C_NULL

    amount = get_pinned_mem()
    @test amount != 0

    p = omp_realloc(p, SIZE * 2, allocator, allocator)

    amount2 = get_pinned_mem()
    # A small allocation should not allocate another page.
    @test amount2 == amount

    p = omp_calloc(1, SIZE, allocator)

    # A small allocation should not allocate another page.
    @test get_pinned_mem() == amount2

    verify0(p, SIZE)

    return 0
end

main()
