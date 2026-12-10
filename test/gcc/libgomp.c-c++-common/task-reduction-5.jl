# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

q::Union{Nothing,Base.RefValue{Int}} = nothing

function bar(p, r, t, s, u)
    @pragma "omp task in_reduction(*: p[], q[], r[s], t[1:u + 1])" begin
        p[] *= 4
        q[] *= 5
        r[s] *= 6
        t[1] *= 8
        t[2] *= 9
    end
end

function foo(p, r, t, s, u)
    p2 = p
    ro = 0  # C pointer r is the array r at offset ro
    @pragma "omp taskgroup task_reduction(*: p[], q[], r[ro + s + 1], t[1:u + 1])" begin
        p = nothing
        s += 1
        bar(p2, r, t, s, u)
        ro += 1
        @pragma "omp taskwait"
        @pragma "omp task in_reduction(*: p2[], q[], r[ro + s - 1], t[1:u + 1])" begin
            p2[] *= 2
            q[] *= 3
            r[ro+s-1] *= 7
            t[1] *= 10
            t[2] *= 11
        end
        u = (~Csize_t(0)) ÷ 4
        s += 1
        p2 = nothing
        global q = nothing
        r = nothing
        t = nothing
    end
end

function main()
    a = Ref(1)
    b = Ref(1)
    c = [1, 0]
    d = [1, 1, -1]
    zero = Threads.Atomic{Int}()
    zero[] = 0
    global q = b
    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp masked" foo(a, c, d, zero[], Csize_t(zero[] + 1))
    end
    @test a[] == 8 && b[] == 15 && c[1] == 42 && c[2] == 0 &&
          d[1] == 80 && d[2] == 99 && d[3] == -1
end

main()
