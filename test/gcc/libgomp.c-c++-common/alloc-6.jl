# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const traits = [omp_alloctrait_t(omp_atk_alignment, 16),
                omp_alloctrait_t(omp_atk_sync_hint, omp_atv_default),
                omp_alloctrait_t(omp_atk_access, omp_atv_default),
                omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb),
                omp_alloctrait_t(omp_atk_partition, omp_atv_environment)]

function main()
    a = omp_init_allocator(omp_default_mem_space, length(traits), traits)
    @test a != omp_null_allocator
    p = omp_alloc(2048, a)
    @test UInt(p) % 16 == 0
    large_sz = ~Csize_t(1023)
    q = omp_alloc(large_sz, a)
    @test q == C_NULL
    q = omp_aligned_alloc(32, large_sz, a)
    @test q == C_NULL
    q = omp_calloc(large_sz ÷ 4, 4, a)
    @test q == C_NULL
    q = omp_aligned_calloc(1, 2, large_sz ÷ 2, a)
    @test q == C_NULL
    omp_free(p, a)
    large_sz = ~Csize_t(0)
    large_sz >>= 1
    large_sz += 1
    @test omp_calloc(2, large_sz, a) == C_NULL
    @test omp_calloc(large_sz, 1024, a) == C_NULL
    @test omp_calloc(large_sz, large_sz, a) == C_NULL
    @test omp_aligned_calloc(16, 2, large_sz, a) == C_NULL
    @test omp_aligned_calloc(32, large_sz, 1024, a) == C_NULL
    @test omp_aligned_calloc(64, large_sz, large_sz, a) == C_NULL
    omp_destroy_allocator(a)
end

main()
