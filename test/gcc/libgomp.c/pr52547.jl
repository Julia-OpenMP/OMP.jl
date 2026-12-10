# Translated to Julia from libgomp/testsuite/libgomp.c/pr52547.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/52547
using OMP, Test

function baz(x, fn)
    return fn(x)
end

function foo(x, y::Ptr{Cint})
    e = 0
    @pragma "omp parallel for reduction(|: e)" for i in 0:x-1
        bar(z) = Int(z - y) ÷ sizeof(Cint)
        if baz(y + i * sizeof(Cint), bar) != i
            e |= 1
        end
    end
    return e
end

function main()
    a = Vector{Cint}(undef, 100)
    for i in 0:99
        a[i+1] = i
    end
    @test GC.@preserve(a, foo(100, pointer(a))) == 0
    return 0
end

main()
