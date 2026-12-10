# Translated to Julia from libgomp/testsuite/libgomp.c/copyin-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

thr::Int = 0
@pragma "omp threadprivate(thr)"

test(l) = l || (thr != omp_get_thread_num() * 2)

function main()
    l = false

    omp_set_dynamic(0)
    omp_set_num_threads(6)

    global thr = 8
    # Broadcast the value to all threads.
    @pragma "omp parallel copyin(thr)" begin end

    @pragma "omp parallel reduction(||: l)" begin
        # Now test if the broadcast succeeded.
        l = thr != 8
        global thr = omp_get_thread_num() * 2
        @pragma "omp barrier"
        l = test(l)
    end

    @test !l
    return 0
end

main()
