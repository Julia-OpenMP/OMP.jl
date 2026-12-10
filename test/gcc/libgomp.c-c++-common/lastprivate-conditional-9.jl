# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/lastprivate-conditional-9.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

v::Int = 0
x::Int = 0

function foo(a)
    @pragma "omp for simd lastprivate(conditional: x) schedule(simd: static) if(simd: false)" for i in 0:127
        if a[i+1] != 0
            global x = a[i+1]
        end
    end
end

function bar(a, b)
    @pragma "omp for simd lastprivate(conditional: x, v) schedule(static, 16) simdlen(1)" for i in 16:127
        if a[i+1] != 0
            global x = a[i+1]
        end
        if b[i+1] != 0
            global v = b[i+1] + 10
        end
    end
end

function baz(a)
    @pragma "omp for simd lastprivate(conditional: x) schedule(simd: dynamic, 16) if(false)" for i in 0:127
        if a[i+1] != 0
            global x = a[i+1] + 5
        end
    end
end

function main()
    a = Vector{Int}(undef, 128)
    b = Vector{Int}(undef, 128)
    for i in 0:127
        a[i+1] = (i % 11) == 2 ? i + 10 : 0
        b[i+1] = (i % 13) == 5 ? i * 2 : 0
    end
    @pragma "omp parallel" foo(a)
    @test x == 133
    global x = -3
    @pragma "omp parallel" bar(b, a)
    @test x == 244 && v == 143
    @pragma "omp parallel" baz(b)
    @test x == 249
end

main()
