# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.19.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const x = Ref{Int}(0)
const p = x

function f1(q)
    q[] = 1
    @pragma "omp flush"
    # x, p, and *q are flushed
    # because they are shared and accessible
    # q is not flushed because it is not shared.
end

function f2(q)
    @pragma "omp barrier"
    q[] = 2
    @pragma "omp barrier"
    # a barrier implies a flush
    # x, p, and *q are flushed
    # because they are shared and accessible
    # q is not flushed because it is not shared.
end

function g(n)
    i = 1
    j = Ref{Int}()
    sum = 0
    p[] = 1
    @pragma "omp parallel reduction(+: sum) num_threads(2)" begin
        f1(j)
        # i, n and sum were not flushed
        # because they were not accessible in f1
        # j was flushed because it was accessible
        sum += j[]
        f2(j)
        # i, n, and sum were not flushed
        # because they were not accessible in f2
        # j was flushed because it was accessible
        sum += i + j[] + p[] + n
    end
    return sum
end

function main()
    result = g(10)
    @test result == 30
    return 0
end

main()
