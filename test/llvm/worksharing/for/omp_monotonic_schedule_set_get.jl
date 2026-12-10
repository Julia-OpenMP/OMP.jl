# Translated to Julia from openmp/runtime/test/worksharing/for/omp_monotonic_schedule_set_get.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# The test checks OMP 5.0 monotonic/nonmonotonic scheduling API
#   1. initial schedule should be (static,0)
#   2. omp_get_schedule() should return the schedule set by omp_set_schedule()
#   3. schedules set inside parallel should not impact outer tasks' schedules
using OMP, Test

global_::Int = 0  # `global` is a Julia keyword
err::Int = 0

sched_append_modifiers(sched, modifiers) = omp_sched_t(Integer(sched) | Integer(modifiers))

# check that sched = hope | modifiers
function check_schedule(extra, sched, chunk, hope_sched, hope_chunk)
    global err
    if sched != hope_sched || chunk != hope_chunk
        @pragma "omp atomic" err += 1
    end
end

function main()
    global global_
    sched0, chunk = Ref{omp_sched_t}(), Ref{Cint}()

    omp_set_dynamic(0)
    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1)

    # check serial region
    omp_get_schedule(sched0, chunk)
    check_schedule("initial", omp_sched_static, 0, sched0[], chunk[])
    # set schedule before the parallel, check it after the parallel
    omp_set_schedule(sched_append_modifiers(omp_sched_dynamic, omp_sched_monotonic), 3)

    @pragma "omp parallel num_threads(3) private(i)" begin
        n_outer_get, c_outer = Ref{omp_sched_t}(), Ref{Cint}()
        tid = omp_get_thread_num()

        n_outer_set = sched_append_modifiers(omp_sched_t(tid + 1), omp_sched_monotonic)  # 1, 2, 3

        # check outer parallel region
        # master sets (static, unchunked), others - (dynamic, 1), (guided, 2)
        # set schedule before inner parallel, check it after the parallel
        omp_set_schedule(n_outer_set, tid)

        # Make sure this schedule doesn't crash the runtime
        @pragma "omp for" for i in 0:99
            @pragma "omp atomic" global_ += 1
        end

        @pragma "omp parallel num_threads(3) private(i) shared(n_outer_set)" begin
            n_inner_get, c_inner_get = Ref{omp_sched_t}(), Ref{Cint}()
            local tid = omp_get_thread_num()

            n_inner_set = omp_sched_t(tid + 1)  # 1, 2, 3
            c_inner_set = (Integer(n_outer_set) % Cint) * Cint(10) +
                          Integer(n_inner_set) % Cint  # 11, 12, 13, 21, 22, 23, 31, 32, 33
            n_inner_set = sched_append_modifiers(n_inner_set, omp_sched_monotonic)
            # schedules set inside parallel should not impact outer schedules
            omp_set_schedule(n_inner_set, c_inner_set)

            # Make sure this schedule doesn't crash the runtime
            @pragma "omp for" for i in 0:99
                @pragma "omp atomic" global_ += 1
            end

            @pragma "omp barrier"
            omp_get_schedule(n_inner_get, c_inner_get)
            check_schedule("inner", n_inner_set, c_inner_set, n_inner_get[], c_inner_get[])
        end

        omp_get_schedule(n_outer_get, c_outer)
        check_schedule("outer", n_outer_set, tid, n_outer_get[], c_outer[])
    end

    omp_get_schedule(sched0, chunk)
    check_schedule("after parallels",
                   sched_append_modifiers(omp_sched_dynamic, omp_sched_monotonic),
                   3, sched0[], chunk[])

    if err > 0
        return 1
    end
    return 0
end

@test main() == 0
