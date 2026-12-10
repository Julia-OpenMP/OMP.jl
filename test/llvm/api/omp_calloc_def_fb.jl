# Translated to Julia from openmp/runtime/test/api/omp_calloc_def_fb.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    at = Vector{omp_alloctrait_t}(undef, 2)
    p = Vector{Ptr{Cvoid}}(undef, 2)
    at[1] = omp_alloctrait_t(omp_atk_pool_size, 2 * 1024 * 1024)
    at[2] = omp_alloctrait_t(omp_atk_fallback, omp_atv_default_mem_fb)
    a = omp_init_allocator(omp_large_cap_mem_space, 2, at)
    @pragma "omp parallel num_threads(2)" begin
        i = omp_get_thread_num()
        p[i+1] = omp_calloc(1024, 1024, a)
        @pragma "omp barrier"
        omp_free(p[i+1], a)
    end
    # Both pointers should be non-NULL
    if p[1] != C_NULL && p[2] != C_NULL
        return 0
    else
        return 1
    end
end

@test main() == 0
