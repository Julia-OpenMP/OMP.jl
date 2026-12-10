# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-11.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# This testcase is mostly the same as alloc-9.c.
# However, on systems where the numa and/or memkind libraries are
# installed, libgomp uses those.  This test ensures that the minimal
# features work. Note: No attempt has been made to verify the parition
# hints interleaved and nearest as the kernal purposely ignore them once
# in a while and it would also require a 'dlopen' dance.
#
# memkind is used for omp_high_bw_mem_space, omp_large_cap_mem_space
# and partition = interleaved, albeit it won't be interleaved for
# omp_large_cap_mem_space.
#
# numa is used for partition = nearest, unless memkind is used.
using OMP, Test

const traits2 = [omp_alloctrait_t(omp_atk_alignment, 16),
                 omp_alloctrait_t(omp_atk_sync_hint, omp_atv_default),
                 omp_alloctrait_t(omp_atk_access, omp_atv_default),
                 omp_alloctrait_t(omp_atk_pool_size, 1024),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb),
                 omp_alloctrait_t(omp_atk_partition, omp_atv_nearest)]
const traits3 = [omp_alloctrait_t(omp_atk_sync_hint, omp_atv_uncontended),
                 omp_alloctrait_t(omp_atk_alignment, 32),
                 omp_alloctrait_t(omp_atk_access, omp_atv_all),
                 omp_alloctrait_t(omp_atk_pool_size, 512),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_allocator_fb),
                 omp_alloctrait_t(omp_atk_fb_data, 0),
                 omp_alloctrait_t(omp_atk_partition, omp_atv_interleaved)]
const traits4 = [omp_alloctrait_t(omp_atk_alignment, 128),
                 omp_alloctrait_t(omp_atk_pool_size, 1024),
                 omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)]

function main()
    p = Ptr{Cint}(omp_alloc(3 * sizeof(Cint), omp_default_mem_alloc))
    traits = [omp_alloctrait_t(omp_atk_alignment, 64),
              omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb),
              omp_alloctrait_t(omp_atk_pool_size, 4096),
              omp_alloctrait_t(omp_atk_partition, omp_atv_nearest)]
    traits5 = [omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb),
               omp_alloctrait_t(omp_atk_pool_size, 4096)]

    @test UInt(p) % Base.datatype_alignment(Cint) == 0
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 2)
    unsafe_store!(p, 3, 3)
    p = Ptr{Cint}(omp_realloc(p, 4 * sizeof(Cint), omp_high_bw_mem_alloc, omp_high_bw_mem_alloc))
    @test (UInt(p) % Base.datatype_alignment(Cint) == 0
           && unsafe_load(p, 1) == 1 && unsafe_load(p, 2) == 2 && unsafe_load(p, 3) == 3)
    unsafe_store!(p, 4, 1)
    unsafe_store!(p, 5, 2)
    unsafe_store!(p, 6, 3)
    unsafe_store!(p, 7, 4)
    p = Ptr{Cint}(omp_realloc(p, 2 * sizeof(Cint), omp_high_bw_mem_alloc, omp_high_bw_mem_alloc))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0 && unsafe_load(p, 1) == 4 && unsafe_load(p, 2) == 5
    unsafe_store!(p, 8, 1)
    unsafe_store!(p, 9, 2)
    @test omp_realloc(p, 0, omp_null_allocator, omp_high_bw_mem_alloc) == C_NULL
    p = Ptr{Cint}(omp_realloc(C_NULL, 2 * sizeof(Cint), omp_large_cap_mem_alloc, omp_null_allocator))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 2)
    p = Ptr{Cint}(omp_realloc(p, 5 * sizeof(Cint), omp_large_cap_mem_alloc, omp_large_cap_mem_alloc))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0 && unsafe_load(p, 1) == 1 && unsafe_load(p, 2) == 2
    unsafe_store!(p, 3, 1)
    unsafe_store!(p, 4, 2)
    unsafe_store!(p, 5, 3)
    unsafe_store!(p, 6, 4)
    unsafe_store!(p, 7, 5)
    omp_free(p, omp_null_allocator)
    omp_set_default_allocator(omp_large_cap_mem_alloc)
    @test omp_realloc(C_NULL, 0, omp_null_allocator, omp_null_allocator) == C_NULL
    p = Ptr{Cint}(omp_alloc(sizeof(Cint), omp_null_allocator))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0
    unsafe_store!(p, 3, 1)
    p = Ptr{Cint}(omp_realloc(p, 3 * sizeof(Cint), omp_null_allocator, omp_null_allocator))
    @test UInt(p) % Base.datatype_alignment(Cint) == 0 && unsafe_load(p, 1) == 3
    unsafe_store!(p, 4, 1)
    unsafe_store!(p, 5, 2)
    unsafe_store!(p, 6, 3)
    @test omp_realloc(p, 0, omp_null_allocator, omp_get_default_allocator()) == C_NULL
    a = omp_init_allocator(omp_default_mem_space, 4, traits)
    @test a != omp_null_allocator
    p = Ptr{Cint}(omp_alloc(sizeof(Cint), a))
    @test UInt(p) % 64 == 0
    unsafe_store!(p, 7, 1)
    p = Ptr{Cint}(omp_realloc(p, 3072, a, a))
    @test UInt(p) % 64 == 0 && unsafe_load(p, 1) == 7
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 3071 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_alloc(sizeof(Cint), a))
    @test UInt(q) % 64 == 0
    unsafe_store!(q, 8, 1)
    @test omp_realloc(q, 3072, a, a) == C_NULL
    omp_free(p, a)
    omp_free(q, a)
    p = Ptr{Cint}(omp_alloc(sizeof(Cint), a))
    unsafe_store!(p, 42, 1)
    p = Ptr{Cint}(omp_realloc(p, 3072, a, a))
    @test unsafe_load(p, 1) == 42
    unsafe_store!(p, 3, 1)
    unsafe_store!(p, 4, 3071 ÷ sizeof(Cint) + 1)
    omp_realloc(p, 0, omp_null_allocator, omp_null_allocator)
    omp_set_default_allocator(a)
    @test omp_get_default_allocator() == a
    p = Ptr{Cint}(omp_alloc(31, omp_null_allocator))
    @test p != C_NULL
    p = Ptr{Cint}(omp_realloc(p, 3072, omp_null_allocator, omp_null_allocator))
    @test p != C_NULL
    q = Ptr{Cint}(omp_alloc(sizeof(Cint), omp_null_allocator))
    @test q != C_NULL
    @test omp_realloc(q, 3072, omp_null_allocator, omp_null_allocator) == C_NULL
    omp_free(p, a)
    omp_free(q, a)
    omp_destroy_allocator(a)

    a = omp_init_allocator(omp_large_cap_mem_space, 2, traits5)
    @test a != omp_null_allocator
    omp_set_default_allocator(a)
    @test omp_get_default_allocator() == a
    p = Ptr{Cint}(omp_alloc(3071, omp_null_allocator))
    @test p != C_NULL
    p = Ptr{Cint}(omp_realloc(p, 3072, omp_null_allocator, omp_null_allocator))
    @test p != C_NULL
    q = Ptr{Cint}(omp_alloc(sizeof(Cint), omp_null_allocator))
    @test q != C_NULL
    @test omp_realloc(q, 3072, omp_null_allocator, omp_null_allocator) == C_NULL
    omp_free(p, a)
    omp_free(q, a)
    omp_destroy_allocator(a)

    a = omp_init_allocator(omp_default_mem_space, length(traits2), traits2)
    @test a != omp_null_allocator
    @test traits3[6].key == omp_atk_fb_data
    traits3[6] = omp_alloctrait_t(traits3[6].key, omp_uintptr_t(a))
    a2 = omp_init_allocator(omp_default_mem_space, length(traits3), traits3)
    @test a2 != omp_null_allocator
    p = Ptr{Cint}(omp_alloc(sizeof(Cint), a2))
    @test UInt(p) % 32 == 0
    unsafe_store!(p, 84, 1)
    p = Ptr{Cint}(omp_realloc(p, 380, a2, a2))
    @test UInt(p) % 32 == 0 && unsafe_load(p, 1) == 84
    unsafe_store!(p, 5, 1)
    unsafe_store!(p, 6, 379 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_alloc(sizeof(Cint), a2))
    @test UInt(q) % 32 == 0
    unsafe_store!(q, 42, 1)
    q = Ptr{Cint}(omp_realloc(q, 768, a2, a2))
    @test UInt(q) % 16 == 0 && unsafe_load(q, 1) == 42
    unsafe_store!(q, 7, 1)
    unsafe_store!(q, 8, 767 ÷ sizeof(Cint) + 1)
    r = Ptr{Cint}(omp_realloc(C_NULL, 512, a2, omp_null_allocator))
    @test UInt(r) % Base.datatype_alignment(Cint) == 0
    unsafe_store!(r, 9, 1)
    unsafe_store!(r, 10, 511 ÷ sizeof(Cint) + 1)
    omp_free(p, omp_null_allocator)
    omp_free(q, a2)
    omp_free(r, omp_null_allocator)
    p = Ptr{Cint}(omp_alloc(sizeof(Cint), a2))
    @test UInt(p) % 32 == 0
    unsafe_store!(p, 85, 1)
    p = Ptr{Cint}(omp_realloc(p, 320, a, a2))
    @test UInt(p) % 16 == 0 && unsafe_load(p, 1) == 85
    unsafe_store!(p, 5, 1)
    unsafe_store!(p, 6, 319 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_alloc(sizeof(Cint), a))
    @test UInt(q) % 16 == 0
    unsafe_store!(q, 43, 1)
    q = Ptr{Cint}(omp_realloc(q, 320, a2, a))
    @test UInt(q) % 32 == 0 && unsafe_load(q, 1) == 43
    unsafe_store!(q, 44, 1)
    unsafe_store!(q, 8, 319 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_realloc(q, 568, a2, a2))
    @test UInt(q) % 16 == 0 && unsafe_load(q, 1) == 44
    unsafe_store!(q, 7, 1)
    unsafe_store!(q, 8, 567 ÷ sizeof(Cint) + 1)
    omp_free(p, omp_null_allocator)
    omp_free(q, a2)
    omp_destroy_allocator(a2)
    omp_destroy_allocator(a)

    a = omp_init_allocator(omp_large_cap_mem_space, length(traits4), traits4)
    @test a != omp_null_allocator
    @test traits3[6].key == omp_atk_fb_data
    traits3[6] = omp_alloctrait_t(traits3[6].key, omp_uintptr_t(a))
    a2 = omp_init_allocator(omp_default_mem_space, length(traits3), traits3)
    @test a2 != omp_null_allocator
    omp_set_default_allocator(a2)
    p = Ptr{Cint}(omp_realloc(C_NULL, 420, omp_null_allocator, omp_null_allocator))
    @test UInt(p) % 32 == 0
    unsafe_store!(p, 5, 1)
    unsafe_store!(p, 6, 419 ÷ sizeof(Cint) + 1)
    q = Ptr{Cint}(omp_realloc(C_NULL, sizeof(Cint), omp_null_allocator, omp_null_allocator))
    @test UInt(q) % 32 == 0
    unsafe_store!(q, 99, 1)
    q = Ptr{Cint}(omp_realloc(q, 700, omp_null_allocator, omp_null_allocator))
    @test UInt(q) % 128 == 0 && unsafe_load(q, 1) == 99
    unsafe_store!(q, 7, 1)
    unsafe_store!(q, 8, 699 ÷ sizeof(Cint) + 1)
    @test omp_realloc(C_NULL, 768, omp_null_allocator, omp_null_allocator) == C_NULL
    omp_free(p, omp_null_allocator)
    @test omp_realloc(q, 0, omp_null_allocator, omp_null_allocator) == C_NULL
    omp_free(C_NULL, omp_null_allocator)
    omp_free(C_NULL, omp_null_allocator)
    omp_destroy_allocator(a2)
    omp_destroy_allocator(a)
end

main()
