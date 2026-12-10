# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/lastprivate-conditional-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

r::Int = 0
s::Int = 0
u::Int = 0
v::Int = 0
t::Int = 0
# int *x: index into a of main (-1 for NULL)
x::Int = -1

function foo(a)
    @pragma "omp for lastprivate(conditional: u, x) ordered" for i in 15:63
        @pragma "omp critical" begin
            if (a[i+1] % 5) == 3
                global u = i
            end
        end
        @pragma "omp ordered" begin
            if (a[i+1] % 7) == 2
                global x = i
            end
        end
    end
    @pragma "omp for lastprivate(conditional: v) reduction(+: r, s) schedule(nonmonotonic: static) reduction(task, +: t)" for i in -3:2:118
        global s += 1
        @pragma "omp taskgroup" begin
            @pragma "omp task in_reduction(+: t)" global t += 1
            if (a[i+4+1] % 11) == 9
                global v = i
            else
                global r += 1
            end
        end
    end
end

function main()
    a = Vector{Int}(undef, 128)
    for i in 0:127
        a[i+1] = i
    end
    @pragma "omp parallel" foo(a)
    @test u == 63 && v == 115 && x == 58 && r == 55 && s == 61 && t == 61
end

main()
