# Translated to Julia from tests/directive/worksharing/for/omp_for_collapse.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../../common.h.jl")

const R = 40
const C = 25

function main()
    seen = zeros(Int, R * C)

    @pragma "omp parallel num_threads(4) shared(seen)" begin
        @pragma "omp for collapse(2)" for i in 0:R-1
            for j in 0:C-1
                @pragma "omp atomic" seen[i*C+j+1] += 1
            end
        end
    end

    for k in 0:R*C-1
        @CHECK_EQ(seen[k+1], 1)
    end

    TEST_PASS()
end

main()
