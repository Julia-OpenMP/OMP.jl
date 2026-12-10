# Translated to Julia from libgomp/testsuite/libgomp.c/task-reduction-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function foo()
    i, j = -1, -1
    function nested()
        i += 1
        j += 1
    end
    nested()
    @pragma "omp taskgroup task_reduction(+: i)" begin
        @pragma "omp task in_reduction(+: i)" i += 1
        @pragma "omp task in_reduction(+: i)" i += 6
    end
    @pragma "omp taskloop reduction(+: j)" for k in 0:1
        j += 5
        @pragma "omp task in_reduction(+: j)" j += 31
    end
    return i + j
end

function bar()
    i, j = 0, 0
    function nested()
        @pragma "omp taskgroup task_reduction(+: i)" begin
            @pragma "omp task in_reduction(+: i)" i += 1
            @pragma "omp task in_reduction(+: i)" i += 7
        end
        @pragma "omp taskloop reduction(+: j)" for k in 0:1
            j += 21
            @pragma "omp task in_reduction(+: j)" j += 8
        end
    end
    nested()
    return i + j
end

function main()
    @test foo() == (1 + 6 + (5 + 31) * 2)
    @test bar() == (1 + 7 + (21 + 8) * 2)
end

main()
