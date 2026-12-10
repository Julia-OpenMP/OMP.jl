# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_schedule_runtime.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test
include("../../omp_testsuite.h.jl")

correct_kind::omp_sched_t = omp_sched_static
correct_chunk_size::Int = 0

function test_omp_for_runtime()
    sum = 0
    error = 0
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2
    kind, chunk_size = Ref{omp_sched_t}(), Ref{Cint}()
    omp_get_schedule(kind, chunk_size)

    if kind[] != correct_kind
        error = 1
    end
    if chunk_size[] != correct_chunk_size
        error = 1
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(runtime)" for i in 1:LOOPCOUNT
            @pragma "omp critical" sum += i
        end
    end
    if known_sum != sum
        error = 1
    end
    return error == 0
end

function main(argv)
    num_failed = 0
    if length(argv) != 2
        return 1
    end
    global correct_kind = omp_sched_t(parse(Int, argv[1]))
    global correct_chunk_size = parse(Int, argv[2])

    for _ in 1:REPETITIONS
        if !test_omp_for_runtime()
            num_failed += 1
        end
    end
    return num_failed
end

# OMP_SCHEDULE=kind[,chunk] -> omp_set_schedule (trapezoidal and static_steal: libomp extensions, no API)
for (OMP_SCHEDULE, argv) in (((omp_sched_static, 0), ["1", "0"]),
                             ((omp_sched_static, 10), ["1", "10"]),
                             ((omp_sched_dynamic, 0), ["2", "1"]),
                             ((omp_sched_dynamic, 11), ["2", "11"]),
                             ((omp_sched_guided, 0), ["3", "1"]),
                             ((omp_sched_guided, 12), ["3", "12"]),
                             ((omp_sched_auto, 0), ["4", "1"]))
    omp_set_schedule(OMP_SCHEDULE...)
    @test main(argv) == 0
end
