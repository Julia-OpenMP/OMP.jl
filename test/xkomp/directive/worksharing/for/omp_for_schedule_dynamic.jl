# Translated to Julia from tests/directive/worksharing/for/omp_for_schedule_dynamic.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../../common.h.jl")

function main()
    seen = zeros(Int, LOOPCOUNT)

    @pragma "omp parallel num_threads(4) shared(seen)" begin
        @pragma "omp for schedule(dynamic, 4)" for i in 0:LOOPCOUNT-1
            @pragma "omp atomic" seen[i+1] += 1
        end
    end

    for i in 0:LOOPCOUNT-1
        @CHECK_EQ(seen[i+1], 1)
    end

    TEST_PASS()
end

main()
