# Translated to Julia from tests/directive/worksharing/for/omp_for_int64.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Signed 64-bit loop counters lower to __kmpc_for_static_init_8, the last of
# the four static worksharing entry points to be implemented in src/kmp/for.cc.
# The unsigned 64-bit path (_8u) is covered by omp_for_unsigned.cc, the signed
# 32-bit one (_4) by omp_for.cc.
using OMP, Test
include("../../../common.h.jl")

function main()
    N = Int64(LOOPCOUNT)
    total = Int64(0)

    @pragma "omp parallel num_threads(4) shared(total)" begin
        @pragma "omp for" for i in Int64(0):N-1
            @pragma "omp atomic" total += 1
        end
    end

    @CHECK_EQ(total, N)

    TEST_PASS()
end

main()
