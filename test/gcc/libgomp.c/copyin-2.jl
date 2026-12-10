# Translated to Julia from libgomp/testsuite/libgomp.c/copyin-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

mutable struct T
    t::Int
    buf::NTuple{64,Cchar}
end
thr::T = T(32, ntuple(_ -> Cchar(0), 64))
@pragma "omp threadprivate(thr)"

function main()
    l = false

    omp_set_dynamic(0)
    omp_set_num_threads(6)

    @pragma "omp parallel copyin(thr) reduction(||: l)" begin
        l = thr.t != 32
        thr.t = omp_get_thread_num() + 11
    end

    @test !(l || thr.t != 11)

    @pragma "omp parallel reduction(||: l)" l = thr.t != omp_get_thread_num() + 11

    @test !l
    return 0
end

main()
