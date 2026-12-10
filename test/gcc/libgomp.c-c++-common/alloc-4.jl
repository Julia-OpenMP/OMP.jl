# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const traits = [omp_alloctrait_t(omp_atk_pool_size, 1),
                omp_alloctrait_t(omp_atk_fallback, omp_atv_abort_fb)]

function main()
    @test omp_alloc(0, omp_null_allocator) == C_NULL
    @test omp_aligned_alloc(64, 0, omp_null_allocator) == C_NULL
    @test (omp_calloc(0, 0, omp_null_allocator) == C_NULL
           && omp_calloc(32, 0, omp_null_allocator) == C_NULL
           && omp_calloc(0, 64, omp_null_allocator) == C_NULL)
    @test (omp_aligned_calloc(32, 0, 0, omp_null_allocator) == C_NULL
           && omp_aligned_calloc(64, 32, 0, omp_null_allocator) == C_NULL
           && omp_aligned_calloc(16, 0, 64, omp_null_allocator) == C_NULL)
    a = omp_init_allocator(omp_default_mem_space, 2, traits)
    if a != omp_null_allocator
        @test (omp_alloc(0, a) == C_NULL
               && omp_alloc(0, a) == C_NULL
               && omp_alloc(0, a) == C_NULL
               && omp_aligned_alloc(16, 0, a) == C_NULL
               && omp_aligned_alloc(128, 0, a) == C_NULL
               && omp_calloc(0, 0, a) == C_NULL
               && omp_calloc(32, 0, a) == C_NULL
               && omp_calloc(0, 64, a) == C_NULL
               && omp_aligned_calloc(32, 0, 0, a) == C_NULL
               && omp_aligned_calloc(64, 32, 0, a) == C_NULL
               && omp_aligned_calloc(16, 0, 64, a) == C_NULL)
        omp_destroy_allocator(a)
    end
end

main()
