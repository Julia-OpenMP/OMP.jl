# Translated to Julia from openmp/runtime/test/parallel/bug54082.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This test is adapted from test_parallel_for_allocate.c in SOLLVE V&V.
# https://github.com/SOLLVE/sollve_vv/blob/master/tests/5.0/parallel_for/test_parallel_for_allocate.c
using OMP, Test

const N = 128

function main()
    errors = 0
    local x::Ptr{Cint}
    result = zeros(Int, N, N)
    successful_alloc = 0

    x_memspace = omp_default_mem_space
    x_traits = [omp_alloctrait_t(omp_atk_alignment, 64)]
    x_alloc = omp_init_allocator(x_memspace, 1, x_traits)

    for i in 0:N-1
        for j in 0:N-1
            result[i+1, j+1] = -1
        end
    end

    @pragma "omp parallel for allocate(x_alloc: x) private(x) shared(result)" for i in 0:N-1
        x = Ptr{Cint}(Libc.malloc(N * sizeof(Cint)))
        if x != C_NULL
            @pragma "omp simd simdlen(16) aligned(x: 64)" for j in 0:N-1
                unsafe_store!(x, j * i, j + 1)
            end
            for j in 0:N-1
                result[i+1, j+1] = unsafe_load(x, j + 1)
            end
            Libc.free(x)
            successful_alloc += 1
        end
    end

    errors += successful_alloc < 1

    for i in 0:N-1
        for j in 0:N-1
            errors += result[i+1, j+1] != i * j
        end
    end

    omp_destroy_allocator(x_alloc)

    return errors
end

@test main() == 0
