# Translated to Julia from libgomp/testsuite/libgomp.c/copyin-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

thr::Int = 32
@pragma "omp threadprivate(thr)"

function main()
    l = false

    omp_set_dynamic(0)
    omp_set_num_threads(6)

    @pragma "omp parallel copyin(thr) reduction(||: l)" begin
        l = thr != 32
        global thr = omp_get_thread_num() + 11
    end

    @test !(l || thr != 11)

    @pragma "omp parallel reduction(||: l)" l = thr != omp_get_thread_num() + 11

    @test !l
    return 0
end

main()
