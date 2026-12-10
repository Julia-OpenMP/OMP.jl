# Translated to Julia from openmp/runtime/test/api/omp_pinned.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    pinned_trait = [omp_alloctrait_t(omp_atk_pinned, omp_atv_true)]
    pinned_alloc = omp_init_allocator(omp_default_mem_space, 1, pinned_trait)
    default_alloc = omp_get_default_allocator()
    a = Ptr{Cdouble}(omp_alloc(10 * sizeof(Cdouble), pinned_alloc))
    b = Ptr{Cdouble}(omp_alloc(10 * sizeof(Cdouble), default_alloc))

    if a == C_NULL || b == C_NULL
        return 1
    end

    @pragma "omp parallel for" for i in 0:9
        unsafe_store!(a, 0, i + 1)
        unsafe_store!(b, 1, i + 1)
    end

    for i in 0:9
        if unsafe_load(a, i + 1) != 0 || unsafe_load(b, i + 1) != 1
            return 1
        end
    end

    omp_free(a, pinned_alloc)
    omp_free(b, default_alloc)

    return 0
end

@test main() == 0
