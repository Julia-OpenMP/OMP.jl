# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    traits = [omp_alloctrait_t(omp_atk_alignment, 64),
              omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb),
              omp_alloctrait_t(omp_atk_pool_size, 4096)]
    a = omp_init_allocator(omp_default_mem_space, 3, traits)
    @test a != omp_null_allocator

    @pragma "omp parallel num_threads(4)" begin
        n = omp_get_thread_num()
        omp_set_default_allocator((n & 1) != 0 ? a : omp_default_mem_alloc)
        p = Ptr{Cdouble}(omp_alloc(1696, omp_null_allocator))
        if p == C_NULL
            abort()
        end
        unsafe_store!(p, 1.0, 1)
        unsafe_store!(p, 2.0, 1695 ÷ sizeof(Cdouble) + 1)
        @pragma "omp barrier"
        omp_set_default_allocator((n & 1) != 0 ? omp_default_mem_alloc : a)
        q = Ptr{Cdouble}(omp_alloc(1696, omp_null_allocator))
        if (n & 1) != 0
            if q == C_NULL
                abort()
            end
            unsafe_store!(q, 3.0, 1)
            unsafe_store!(q, 4.0, 1695 ÷ sizeof(Cdouble) + 1)
        elseif q != C_NULL
            abort()
        end
        @pragma "omp barrier"
        omp_free(p, omp_null_allocator)
        omp_free(q, omp_null_allocator)
        omp_set_default_allocator(omp_default_mem_alloc)
    end
    omp_destroy_allocator(a)
end

main()
@test aborts[] == 0
