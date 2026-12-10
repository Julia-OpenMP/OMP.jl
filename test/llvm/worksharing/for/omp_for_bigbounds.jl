# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_bigbounds.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Test that large bounds are handled properly and calculations of
# loop iterations don't accidentally overflow
using OMP, Test
include("../../omp_testsuite.h.jl")

const INCR = 50000000
const MY_MAX = 2000000000
const MY_MIN = -2000000000

const INT_MIN = typemin(Cint)
const INT_MAX = typemax(Cint)

a::Int = 0
b::Int = 0
a_known_value::Int = 0
b_known_value::Int = 0

# one function per MY_SCHEDULE (static, dynamic, guided)
function test_omp_for_bigbounds_static()
    global a, b
    a = 0
    b = 0
    @pragma "omp parallel" begin
        @pragma "omp for schedule(static) reduction(+:a)" for i in INT_MIN:Cint(INCR):Cint(MY_MAX - 1)
            a += 1
        end
        @pragma "omp for schedule(static) reduction(+:b)" for i in INT_MAX:Cint(-INCR):Cint(MY_MIN)
            b += 1
        end
    end
    return a == a_known_value && b == b_known_value
end

function test_omp_for_bigbounds_dynamic()
    global a, b
    a = 0
    b = 0
    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic) reduction(+:a)" for i in INT_MIN:Cint(INCR):Cint(MY_MAX - 1)
            a += 1
        end
        @pragma "omp for schedule(dynamic) reduction(+:b)" for i in INT_MAX:Cint(-INCR):Cint(MY_MIN)
            b += 1
        end
    end
    return a == a_known_value && b == b_known_value
end

function test_omp_for_bigbounds_guided()
    global a, b
    a = 0
    b = 0
    @pragma "omp parallel" begin
        @pragma "omp for schedule(guided) reduction(+:a)" for i in INT_MIN:Cint(INCR):Cint(MY_MAX - 1)
            a += 1
        end
        @pragma "omp for schedule(guided) reduction(+:b)" for i in INT_MAX:Cint(-INCR):Cint(MY_MIN)
            b += 1
        end
    end
    return a == a_known_value && b == b_known_value
end

a_known_value = 0
for i in INT_MIN:Cint(INCR):Cint(MY_MAX - 1)
    global a_known_value += 1
end

b_known_value = 0
for i in INT_MAX:Cint(-INCR):Cint(MY_MIN)
    global b_known_value += 1
end

for test_omp_for_bigbounds in (test_omp_for_bigbounds_static, test_omp_for_bigbounds_dynamic,
                               test_omp_for_bigbounds_guided)
    for _ in 1:REPETITIONS
        @test test_omp_for_bigbounds()
    end
end
