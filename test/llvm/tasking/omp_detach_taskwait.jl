# Translated to Julia from openmp/runtime/test/tasking/omp_detach_taskwait.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            event = omp_event_handle_t(0)
            @pragma "omp task detach(event)" begin
                omp_fulfill_event(event)
            end
            @pragma "omp taskwait"
        end
    end
    return 0
end

# RUN lines: env OMP_NUM_THREADS=3, then env OMP_NUM_THREADS=1
nthreads = omp_get_max_threads()
for num_threads in (3, 1)
    omp_set_num_threads(num_threads)
    @test main() == 0
end
omp_set_num_threads(nthreads)
