# Translated to Julia from openmp/runtime/test/tasking/issue-94260-1.cpp of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# The number of times to run each test
const NTIMES = 2

# Every thread creates a single "increment" task
function test_tasks()
    for i in 0:99
        @pragma "omp task" begin
            tid = omp_get_thread_num()
        end
    end
end

# Testing single level of parallelism with increment tasks
function test_base(nthreads)
    @pragma "omp parallel num_threads(nthreads)" begin
        test_tasks()
    end
end

# Testing nested parallel with increment tasks
# first = nthreads of outer parallel
# second = nthreads of nested parallel
function test_nest(first, second)
    @pragma "omp parallel num_threads(first)" begin
        for i in 0:99
            @pragma "omp task" begin
                tid = omp_get_thread_num()
            end
        end
        test_base(second)
    end
end

function run_ntimes(n, func, args...)
    for i in 0:n-1
        func(args...)
    end
end

function main()
    omp_set_max_active_levels(5)

    for i in 0:99
        run_ntimes(NTIMES, test_nest, 4, 3)
        run_ntimes(NTIMES, test_nest, 2, 1)
    end

    return 0
end

@test main() == 0
