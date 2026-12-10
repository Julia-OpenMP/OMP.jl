# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const traits2 = [omp_alloctrait_t(omp_atk_alignment, 16),
                 omp_alloctrait_t(omp_atk_sync_hint, omp_atv_default),
                 omp_alloctrait_t(omp_atk_access, omp_atv_default),
                 omp_alloctrait_t(omp_atk_pool_size, 1024),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb),
                 omp_alloctrait_t(omp_atk_partition, omp_atv_environment)]
const traits3 = [omp_alloctrait_t(omp_atk_sync_hint, omp_atv_uncontended),
                 omp_alloctrait_t(omp_atk_alignment, 32),
                 omp_alloctrait_t(omp_atk_access, omp_atv_all),
                 omp_alloctrait_t(omp_atk_pool_size, 512),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_allocator_fb),
                 omp_alloctrait_t(omp_atk_fb_data, 0),
                 omp_alloctrait_t(omp_atk_partition, omp_atv_default)]
const traits4 = [omp_alloctrait_t(omp_atk_alignment, 128),
                 omp_alloctrait_t(omp_atk_pool_size, 1024),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)]

function main()
    p = Ptr{Cint}(omp_aligned_calloc(sizeof(Cint), 3, sizeof(Cint), omp_default_mem_alloc))
    traits = [omp_alloctrait_t(omp_atk_alignment, 64),
              omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb),
              omp_alloctrait_t(omp_atk_pool_size, 4096)]

    @test (UInt(p) % Base.datatype_alignment(Cint) == 0
           && unsafe_load(p, 1) == 0 && unsafe_load(p, 2) == 0 && unsafe_load(p, 3) == 0)
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 2)
    unsafe_store!(p, 3, 3)
    omp_free(p, omp_default_mem_alloc)
    p = Ptr{Cint}(omp_aligned_calloc(2 * sizeof(Cint), 1, 2 * sizeof(Cint), omp_default_mem_alloc))
    @test UInt(p) % (2 * sizeof(Cint)) == 0 && unsafe_load(p, 1) == 0 && unsafe_load(p, 2) == 0
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 2)
    omp_free(p, omp_null_allocator)
    omp_set_default_allocator(omp_default_mem_alloc)
    p = Ptr{Cint}(omp_aligned_calloc(1, 1, sizeof(Cint), omp_null_allocator))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0 && unsafe_load(p, 1) == 0
    unsafe_store!(p, 3, 1)
    omp_free(p, omp_get_default_allocator())

    a = omp_init_allocator(omp_default_mem_space, 3, traits)
    @test a != omp_null_allocator
    p = Ptr{Cint}(omp_aligned_calloc(32, 3, 1024, a))
    @test UInt(p) % 64 == 0
    @test all(==(0), unsafe_wrap(Array, p, 3072 ÷ sizeof(Cint)))
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 3071 ÷ sizeof(Cint) + 1)
    @test omp_aligned_calloc(8, 192, 16, a) == C_NULL
    omp_free(p, a)
    p = Ptr{Cint}(omp_aligned_calloc(128, 6, 512, a))
    @test UInt(p) % 128 == 0
    @test all(==(0), unsafe_wrap(Array, p, 3072 ÷ sizeof(Cint)))
    unsafe_store!(p, 3, 1)
    unsafe_store!(p, 4, 3071 ÷ sizeof(Cint) + 1)
    omp_free(p, omp_null_allocator)
    omp_set_default_allocator(a)
    @test omp_get_default_allocator() == a
    p = Ptr{Cint}(omp_aligned_calloc(64, 12, 256, omp_null_allocator))
    @test all(==(0), unsafe_wrap(Array, p, 3072 ÷ sizeof(Cint)))
    @test omp_aligned_calloc(8, 128, 24, omp_null_allocator) == C_NULL
    omp_free(p, a)
    omp_destroy_allocator(a)

    a = omp_init_allocator(omp_default_mem_space, length(traits2), traits2)
    @test a != omp_null_allocator
    @test traits3[6].key == omp_atk_fb_data
    traits3[6] = omp_alloctrait_t(traits3[6].key, omp_uintptr_t(a))
    a2 = omp_init_allocator(omp_default_mem_space, length(traits3), traits3)
    @test a2 != omp_null_allocator
    p = Ptr{Cint}(omp_aligned_calloc(4, 5, 84, a2))
    @test all(==(0), unsafe_wrap(Array, p, 420 ÷ sizeof(Cint)))
    @test UInt(p) % 32 == 0
    unsafe_store!(p, 5, 1)
    unsafe_store!(p, 6, 419 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_aligned_calloc(8, 24, 32, a2))
    @test UInt(q) % 16 == 0
    @test all(==(0), unsafe_wrap(Array, q, 768 ÷ sizeof(Cint)))
    unsafe_store!(q, 7, 1)
    unsafe_store!(q, 8, 767 ÷ sizeof(Cint) + 1)
    r = Ptr{Cint}(omp_aligned_calloc(8, 64, 8, a2))
    @test UInt(r) % 8 == 0
    @test all(==(0), unsafe_wrap(Array, r, 512 ÷ sizeof(Cint)))
    unsafe_store!(r, 9, 1)
    unsafe_store!(r, 10, 511 ÷ sizeof(Cint) + 1)
    omp_free(p, omp_null_allocator)
    omp_free(q, a2)
    omp_free(r, omp_null_allocator)
    omp_destroy_allocator(a2)
    omp_destroy_allocator(a)

    a = omp_init_allocator(omp_default_mem_space, length(traits4), traits4)
    @test a != omp_null_allocator
    @test traits3[6].key == omp_atk_fb_data
    traits3[6] = omp_alloctrait_t(traits3[6].key, omp_uintptr_t(a))
    a2 = omp_init_allocator(omp_default_mem_space, length(traits3), traits3)
    @test a2 != omp_null_allocator
    omp_set_default_allocator(a2)
    p = Ptr{Cint}(omp_aligned_calloc(4, 21, 20, omp_null_allocator))
    @test UInt(p) % 32 == 0
    @test all(==(0), unsafe_wrap(Array, p, 420 ÷ sizeof(Cint)))
    unsafe_store!(p, 5, 1)
    unsafe_store!(p, 6, 419 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_aligned_calloc(64, 12, 64, omp_null_allocator))
    @test UInt(q) % 128 == 0
    @test all(==(0), unsafe_wrap(Array, q, 768 ÷ sizeof(Cint)))
    unsafe_store!(q, 7, 1)
    unsafe_store!(q, 8, 767 ÷ sizeof(Cint) + 1)
    @test omp_aligned_calloc(8, 24, 32, omp_null_allocator) == C_NULL
    omp_free(p, omp_null_allocator)
    omp_free(q, omp_null_allocator)
    omp_free(C_NULL, omp_null_allocator)
    omp_free(C_NULL, omp_null_allocator)
    omp_destroy_allocator(a2)
    omp_destroy_allocator(a)
end

main()
