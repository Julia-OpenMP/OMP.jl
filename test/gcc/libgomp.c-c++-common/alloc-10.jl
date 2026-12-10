# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/alloc-10.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const traits = [omp_alloctrait_t(omp_atk_alignment, 64),
                omp_alloctrait_t(omp_atk_sync_hint, omp_atv_serialized),
                omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)]

function main()
    a = omp_init_allocator(omp_default_mem_space, 3, traits)
    @test a != omp_null_allocator
    p = Ptr{Cint}(omp_alloc(3072, a))
    @test UInt(p) % 64 == 0
    unsafe_store!(p, 1, 1)
    unsafe_store!(p, 2, 3071 ÷ sizeof(Cint) + 1)
    omp_free(p, a)
    omp_destroy_allocator(a)
end

main()
