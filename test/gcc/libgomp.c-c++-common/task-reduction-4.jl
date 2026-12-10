# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function bar(p)
    p[] *= 2
    @pragma "omp task in_reduction(*: p[])" p[] *= 3
end

function foo(p, q)
    @pragma "omp taskgroup task_reduction(*: p[])" begin
        @pragma "omp task in_reduction(*: p[])" bar(p)
        @pragma "omp task in_reduction(*: p[])" bar(p)
        bar(p)
        @pragma "omp taskgroup task_reduction(*: q[])" begin
            @pragma "omp task in_reduction(*: q[])" bar(q)
            @pragma "omp task in_reduction(*: q[])" bar(q)
            @pragma "omp task in_reduction(*: q[])" bar(q)
            bar(q)
            @pragma "omp task in_reduction(*: p[])" begin
                @pragma "omp taskgroup task_reduction(*: p[])" begin
                    @pragma "omp task in_reduction(*: p[])" bar(p)
                    p[] *= 2
                    @pragma "omp task in_reduction(*: p[])" bar(p)
                end
            end
        end
    end
end

function main()
    p = Ref{Clonglong}(1)
    q = Ref{Clonglong}(1)
    foo(p, q)
    @test p[] == 6 * 6 * 6 * 6 * 6 * 2 && q[] == 6 * 6 * 6 * 6
    p[] = 1
    q[] = 1
    @pragma "omp taskgroup" foo(p, q)
    @test p[] == 6 * 6 * 6 * 6 * 6 * 2 && q[] == 6 * 6 * 6 * 6
    p[] = 1
    q[] = 1
    @pragma "omp parallel" begin
        @pragma "omp single" foo(p, q)
    end
    @test p[] == 6 * 6 * 6 * 6 * 6 * 2 && q[] == 6 * 6 * 6 * 6
end

main()
