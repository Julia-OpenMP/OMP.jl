# Translated to Julia from openmp/runtime/test/tasking/omp_task_red_taskloop.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

r::Int = 0

work(k, l) = k + l + 1

function bar(i)
    global r
    @pragma "omp taskgroup task_reduction(+: r)" begin
        th_gen = omp_get_thread_num()
        @pragma "omp task in_reduction(+: r) firstprivate(i, th_gen)" begin
            r += work(i, 0)
        end
        @pragma "omp task in_reduction(+: r) firstprivate(i, th_gen)" begin
            r += work(i, 1)
        end
    end
end

function foo()
    global r
    th_gen = omp_get_thread_num()
    @pragma "omp taskgroup task_reduction(+: r)" begin
        bar(0)
    end
    @pragma "omp taskloop reduction(+: r) firstprivate(th_gen)" for i in 1:3
        bar(i)
        @pragma "omp task in_reduction(+: r)" r += i
    end
    return 0
end

# res = ((1+2)+(2+3)+(3+4)+(4+5)+1+2+3) = 30
const res = 30

function main()
    global r = 0
    @pragma "omp parallel num_threads(2)" begin
        # barrier ensures threads have started before tasks creation
        @pragma "omp barrier"
        # single ensures no race condition between taskgroup reductions
        @pragma "omp single nowait" foo()
    end
    if r == res
        return 0
    else
        return 1
    end
end

@test main() == 0
