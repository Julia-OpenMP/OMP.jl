# Translated to Julia from libgomp/testsuite/libgomp.c/lib-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    kind = Ref{omp_sched_t}()
    modifier = Ref{Cint}()

    omp_set_schedule(omp_sched_static, 32)
    omp_get_schedule(kind, modifier)
    @test kind[] == omp_sched_static && modifier[] == 32
    omp_set_schedule(omp_sched_guided, 4)
    omp_get_schedule(kind, modifier)
    @test kind[] == omp_sched_guided && modifier[] == 4
    @test omp_get_thread_limit() >= 0
    omp_set_max_active_levels(6)
    @test omp_get_max_active_levels() == 6
    @test omp_get_max_active_levels() <= omp_get_supported_active_levels()
end

main()
