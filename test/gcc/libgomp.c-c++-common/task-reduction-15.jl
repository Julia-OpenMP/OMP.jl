# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-15.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/101167
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

mutable struct S
    a::Int
    b::Int
    c::Vector{Int}
end

function init(x::S)
    x.a = 0
    x.b = 0
    x.c[1] = 0
    x.c[2] = 0
end

function merge(x::S, y::S)
    x.a += y.a
    x.b += y.b
end

@pragma "omp declare reduction((+) : S) combiner(merge(omp_out, omp_in)) initializer(init(omp_priv))"

function foo(x::S)
    @pragma "omp taskgroup task_reduction(+: x)" begin
        @pragma "omp task in_reduction(+: x)" begin
            x.a += 1
            x.b += 1
        end
        @pragma "omp task in_reduction(+: x)" begin
            x.a += 4
            x.b += 14
        end
        @pragma "omp task in_reduction(+: x)" begin
            x.a += 9
            x.b += 19
        end
    end
    (x.a != 56 || x.b != 86) && abort()
end

function main()
    x = S(42, 52, [0, 0])
    @pragma "omp parallel masked num_threads(3)" foo(x)
end

main()
@test aborts[] == 0
