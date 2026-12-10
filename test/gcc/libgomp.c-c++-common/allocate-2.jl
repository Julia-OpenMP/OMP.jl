# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/allocate-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

zero::Cint = 0

function allocator(h)
    if zero != 0
        return h
    else
        abort()
    end
end

function align(a)
    if zero != 0
        return omp_default_mem_alloc
    else
        abort()
    end
end

function main()
    x, y = 1, 2
    @pragma "omp parallel num_threads(2) firstprivate(x, y) allocate(allocator(omp_default_mem_alloc): x) allocate(align(16): y)" begin
        if x != 1 || y != 2
            abort()
        end
        # Julia has no address of scalar variables: the alignment of y is not checked.
    end
end

main()
@test aborts[] == 0
