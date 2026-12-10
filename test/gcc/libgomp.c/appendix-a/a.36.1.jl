# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.36.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function do_by_16(x, iam, ipoints)
end

function a36(x, npoints)
    omp_set_dynamic(0)
    omp_set_num_threads(16)
    @pragma "omp parallel shared(x, npoints) private(iam, ipoints)" begin
        omp_get_num_threads() != 16 && abort()
        iam = omp_get_thread_num()
        ipoints = npoints ÷ 16
        do_by_16(x, iam, ipoints)
    end
end

function main()
    a = Vector{Float32}(undef, 10)
    a36(a, 10)
    return 0
end

main()
@test aborts[] == 0
