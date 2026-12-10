# Translated to Julia from tests/directive/worksharing/for/omp_for_reduction.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../../common.h.jl")

function main()
    sum = 0

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp for reduction(+: sum)" for i in 0:LOOPCOUNT-1
            sum += i
        end
    end

    @CHECK_EQ(sum, (LOOPCOUNT - 1) * LOOPCOUNT ÷ 2)

    TEST_PASS()
end

main()
