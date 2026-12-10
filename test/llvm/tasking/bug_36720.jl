# Translated to Julia from openmp/runtime/test/tasking/bug_36720.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Bugzilla: https://bugs.llvm.org/show_bug.cgi?id=36720
#
# Assertion failure at kmp_runtime.cpp(1715): nthreads > 0.
# OMP: Error #13: Assertion failure at kmp_runtime.cpp(1715).
#
# The assertion fails even with OMP_NUM_THREADS=1. If the second task is removed,
# everything runs to completion. If the "omp parallel for" directives are removed
# from inside the tasks, once again everything runs fine.
using OMP, Test

const N = 1024

function main()
    @pragma "omp task" begin
        @pragma "omp parallel for" for i in 0:N-1
            nothing
        end
    end

    @pragma "omp task" begin
        @pragma "omp parallel for" for i in 0:N-1
            nothing
        end
    end

    @pragma "omp taskwait"

    return 0
end

@test main() == 0
