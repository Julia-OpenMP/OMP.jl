# Translated to Julia from openmp/runtime/test/api/omp_realloc_null_ptr.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    at = Vector{omp_alloctrait_t}(undef, 2)
    ptr = Vector{Ptr{Cvoid}}(undef, 2)
    nptr = Vector{Ptr{Cvoid}}(undef, 2)
    at[1] = omp_alloctrait_t(omp_atk_pool_size, 2 * 1024 * 1024)
    at[2] = omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb)

    a = omp_init_allocator(omp_large_cap_mem_space, 2, at)
    f_a = omp_init_allocator(omp_default_mem_space, 2, at)

    @pragma "omp parallel num_threads(2)" begin
        i = omp_get_thread_num()
        ptr[i+1] = omp_alloc(0, f_a)
        @pragma "omp barrier"
        nptr[i+1] = omp_realloc(ptr[i+1], 1024 * 1024, a, f_a)
        @pragma "omp barrier"
        omp_free(nptr[i+1], a)
    end

    # Both ptr pointers should be NULL
    if ptr[1] != C_NULL || ptr[2] != C_NULL
        return 1
    end
    # Both nptr pointers should be non-NULL
    if nptr[1] == C_NULL || nptr[2] == C_NULL
        return 1
    end
    return 0
end

@test main() == 0
