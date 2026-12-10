# Translated to Julia from openmp/runtime/test/api/omp_in_explicit_task.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# exit(1) in code run by OpenMP threads, where `@test` cannot record
const failures = Threads.Atomic{Int}(0)
fail() = (Threads.atomic_add!(failures, 1); nothing)

function main()
    res = omp_in_explicit_task()
    if res != 0
        return 1
    end
    @pragma "omp parallel num_threads(2)" begin
        r = omp_in_explicit_task()
        if r != 0
            fail()
        end
        @pragma "omp task" begin
            local r = omp_in_explicit_task()
            if r == 0
                fail()
            end
        end
        @pragma "omp task" begin
            local r = omp_in_explicit_task()
            if r == 0
                fail()
            end
        end
    end
    res = omp_in_explicit_task()
    if res != 0
        return 1
    end
    return 0
end

@test main() == 0
@test failures[] == 0
