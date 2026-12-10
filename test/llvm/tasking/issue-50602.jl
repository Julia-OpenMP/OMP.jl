# Translated to Julia from openmp/runtime/test/tasking/issue-50602.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main(use_hidden_helpers)
    omp_set_max_active_levels(1)
    omp_set_dynamic(0)

    for i in 0:9
        @pragma "omp parallel" begin
            if !use_hidden_helpers
                event = omp_event_handle_t(0)
            end
            a = 0

            if use_hidden_helpers
                @pragma "omp target map(tofrom: a) nowait" begin
                    a = 1
                end
            else
                @pragma "omp task shared(a) detach(event)" begin
                    a = 1
                end
            end

            @pragma "omp parallel" begin
                a = 2
            end

            if !use_hidden_helpers
                omp_fulfill_event(event)
            end

            @pragma "omp taskwait"
        end
    end
    return 0
end

# RUN lines: with and without -DUSE_HIDDEN_HELPERS=1, with and without env OMP_NUM_THREADS=1
nthreads = omp_get_max_threads()
for use_hidden_helpers in (false, true), num_threads in (nthreads, 1)
    omp_set_num_threads(num_threads)
    @test main(use_hidden_helpers) == 0
end
omp_set_num_threads(nthreads)
