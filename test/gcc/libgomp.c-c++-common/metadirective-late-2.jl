# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/metadirective-late-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test late resolution of metadirectives with dynamic selectors
# in "declare simd" functions.  All the variants do the same thing;
# the purpose of this test is to ensure that the "condition" predicates
# are all called, and in the correct order.
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

pcount::Int = 0

function ptrue(n)
    global pcount += 1
    if pcount != n
        abort()
    end
    return true
end

function pfalse(n)
    global pcount += 1
    if pcount != n
        abort()
    end
    return false
end

const N = 256

@pragma "omp declare simd" function f(a)
    @pragma """omp metadirective
        when(construct={simd}: nothing)
        when(user={condition(score(100): pfalse(1))}: nothing)
        when(user={condition(score(90): pfalse(2))}: nothing)
        when(user={condition(score(70): (ptrue(5) && pfalse(6)))}: nothing)
        when(user={condition(score(80): (pfalse(3) || pfalse(4)))}: nothing)
        when(user={condition(score(60): (ptrue(7) ? pfalse(8) : ptrue(8)))}: nothing)
        otherwise(nothing)""" for i in 0:N-1
        a[i+1] += i
    end
end

const a = zeros(Int, N)

function main()
    f(a)
    for i in 0:N-1
        @test a[i+1] == i
    end
end

main()
@test aborts[] == 0
