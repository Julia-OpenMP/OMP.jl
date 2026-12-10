# Translated to Julia from tests/directive/worksharing/for/omp_for_unsigned.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# The signed 32-bit path (__kmpc_for_static_init_4) is covered by omp_for.cc.
# This test exercises the *unsigned* worksharing entry points, which are
# implemented in src/kmp/for.cc but otherwise untested:
#   - `unsigned`            -> __kmpc_for_static_init_4u
#   - `unsigned long long`  -> __kmpc_for_static_init_8u
using OMP, Test
include("../../../common.h.jl")

function test_u32()
    seen = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel num_threads(4) shared(seen)" begin
        @pragma "omp for" for i in Cuint(0):Cuint(LOOPCOUNT)-Cuint(1)
            @pragma "omp atomic" seen[i+1] += 1
        end
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

function test_u64()
    seen = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel num_threads(4) shared(seen)" begin
        @pragma "omp for" for i in Culonglong(0):Culonglong(LOOPCOUNT)-Culonglong(1)
            @pragma "omp atomic" seen[Int(i)+1] += 1
        end
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end
end

for r in 1:REPETITIONS
    test_u32()
    test_u64()
end
TEST_PASS()
