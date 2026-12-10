# Translated to Julia from openmp/runtime/test/target/target_thread_limit.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# The lines printed by the original are counted, and the printed values recorded, then
# checked as its FileCheck lines.
const foo_lines = Threads.Atomic{Int}(0)

function foo()
    @pragma "omp parallel num_threads(10)" begin
        Threads.atomic_add!(foo_lines, 1)
    end
end

function main()
    tl = 4
    limits = zeros(Int, 3)
    counts = zeros(Int, 2)
    lines2 = Threads.Atomic{Int}(0)
    lines10 = Threads.Atomic{Int}(0)
    lines_set2 = Threads.Atomic{Int}(0)

    @pragma "omp target thread_limit(tl)" begin
        limits[1] = omp_get_thread_limit()
        count = 0
        # check whether thread_limit is honoured
        @pragma "omp parallel reduction(+: count)" begin
            count += 1
        end
        counts[1] = count

        # check whether num_threads is honoured
        @pragma "omp parallel num_threads(2)" begin
            Threads.atomic_add!(lines2, 1)
        end

        # check whether thread_limit is honoured when there is a conflicting
        # num_threads
        @pragma "omp parallel num_threads(10)" begin
            Threads.atomic_add!(lines10, 1)
        end

        # check whether threads are limited across functions
        foo()

        # check if user can set num_threads at runtime
        omp_set_num_threads(2)
        @pragma "omp parallel" begin
            Threads.atomic_add!(lines_set2, 1)
        end

        # make sure thread_limit is unaffected by omp_set_num_threads
        limits[2] = omp_get_thread_limit()
    end
    @test limits[1] == 4
    @test counts[1] in 1:4
    @test lines2[] == 2
    @test lines10[] == 4
    @test foo_lines[] == 4
    @test lines_set2[] == 2
    @test limits[2] == 4

    # checking consecutive target regions with different thread_limits
    @pragma "omp target thread_limit(3)" begin
        limits[3] = omp_get_thread_limit()
        count = 0
        @pragma "omp parallel reduction(+: count)" begin
            count += 1
        end
        counts[2] = count
    end
    @test limits[3] == 3
    @test counts[2] in 1:3

    # confirm that thread_limit's effects are limited to target region
    main_lines10 = Threads.Atomic{Int}(0)
    @pragma "omp parallel num_threads(10)" begin
        Threads.atomic_add!(main_lines10, 1)
    end
    @test main_lines10[] == 10

    # check combined target directives which support thread_limit
    # target parallel
    tp_lines = [Threads.Atomic{Int}(0) for _ in 1:3]
    @pragma "omp target parallel thread_limit(2)" Threads.atomic_add!(tp_lines[1], 1)
    @test tp_lines[1][] == 2

    @pragma "omp target parallel num_threads(2) thread_limit(3)" Threads.atomic_add!(tp_lines[2], 1)
    @test tp_lines[2][] == 2

    @pragma "omp target parallel num_threads(3) thread_limit(2)" Threads.atomic_add!(tp_lines[3], 1)
    @test tp_lines[3][] == 2

    # target parallel for
    tnums = fill(-1, 5)
    @pragma "omp target parallel for thread_limit(2)" for i in 0:4
        tnums[i+1] = omp_get_thread_num()
    end
    @test all(in((0, 1)), tnums)

    # target parallel for simd
    tnums = fill(-1, 5)
    @pragma "omp target parallel for simd thread_limit(2)" for i in 0:4
        tnums[i+1] = omp_get_thread_num()
    end
    @test all(in((0, 1)), tnums)

    # target simd
    tnums = fill(-1, 5)
    @pragma "omp target simd thread_limit(2)" for i in 0:4
        tnums[i+1] = omp_get_thread_num()
    end
    @test all(in((0, 1)), tnums)

    # target parallel loop (not checked by the original)
    @pragma "omp target parallel loop thread_limit(2)" for i in 0:4
        omp_get_thread_num()
    end
    return 0
end

main()
