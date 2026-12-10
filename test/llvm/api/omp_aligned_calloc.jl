# Translated to Julia from openmp/runtime/test/api/omp_aligned_calloc.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const NTH = 8
const AL0 = 64
const AL1 = 128

function main()
    err = 0
    at = Vector{omp_alloctrait_t}(undef, 3)
    p = Vector{Ptr{Cvoid}}(undef, NTH)
    at[1] = omp_alloctrait_t(omp_atk_pool_size, 16 * 1024 * 1024)
    at[2] = omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)
    a = omp_init_allocator(omp_large_cap_mem_space, 2, at)
    @pragma "omp parallel num_threads(8)" begin
        i = omp_get_thread_num()
        p[i+1] = omp_aligned_calloc(AL0, 1024 * 128, 8, a)  # API's alignment only
        @pragma "omp barrier"
        if UInt(p[i+1]) % AL0 != 0
            @pragma "omp atomic" err += 1
        end
        omp_free(p[i+1], a)
    end
    omp_destroy_allocator(a)
    at[3] = omp_alloctrait_t(omp_atk_alignment, AL1)
    a = omp_init_allocator(omp_large_cap_mem_space, 3, at)
    if a != omp_null_allocator
        @pragma "omp parallel num_threads(8)" begin
            i = omp_get_thread_num()
            p[i+1] = omp_aligned_calloc(AL0, 1024 * 128, 8, a)  # allocator's alignment wins
            @pragma "omp barrier"
            if UInt(p[i+1]) % AL1 != 0
                @pragma "omp atomic" err += 1
            end
            omp_free(p[i+1], a)
        end
    end
    omp_destroy_allocator(a)
    at[3] = omp_alloctrait_t(omp_atk_alignment, AL0)
    a = omp_init_allocator(omp_large_cap_mem_space, 3, at)
    @pragma "omp parallel num_threads(8)" begin
        i = omp_get_thread_num()
        p[i+1] = omp_aligned_calloc(AL1, 1024 * 128, 8, a)  # API's alignment wins
        @pragma "omp barrier"
        if UInt(p[i+1]) % AL1 != 0
            @pragma "omp atomic" err += 1
        end
        omp_free(p[i+1], a)
    end
    omp_destroy_allocator(a)

    if err == 0
        return 0
    else
        return 1
    end
end

@test main() == 0
