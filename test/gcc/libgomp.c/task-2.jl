# Translated to Julia from libgomp/testsuite/libgomp.c/task-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function f1()
    a, e = 6, 0
    nested(x) = x + a
    @pragma "omp task" begin
        n = nested(5)
        if n != 11
            @pragma "omp atomic" e += 1
        end
    end
    @pragma "omp taskwait"
    return e
end

function f2()
    a, e = 6, 0
    nested(x) = x + a
    a = nested(4)
    @pragma "omp task" begin
        if a != 10
            @pragma "omp atomic" e += 1
        end
    end
    @pragma "omp taskwait"
    return e
end

function main()
    e = 0
    @pragma "omp parallel num_threads(4) reduction(+: e)" begin
        e += f1()
        e += f2()
    end
    @test e == 0
end

main()
