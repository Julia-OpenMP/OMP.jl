# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

q::Int = 0
r::Int = 0
e::Int = 0

function foo(a, b)
    global q, e
    @pragma "omp taskloop lastprivate(q) nogroup" for d in a:2:b-1
        q = d
        if d < 2 || d > 6 || (d & 1) != 0
            @pragma "omp atomic" e |= 1
        end
    end
end

function bar(a, b)
    global e
    q = 7
    @pragma "omp taskloop lastprivate(q)" for d in a:b-1
        if d < 12 || d > 17
            @pragma "omp atomic" e |= 1
        end
        q = d
    end
    return q
end

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            foo(2, 7)
            global r = bar(12, 18)
        end
    end
    @test q == 6 && r == 17 && e == 0
end

main()
