# Translated to Julia from tests/directive/worksharing/sections/omp_sections.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../../common.h.jl")

function main()
    a, b, c = 0, 0, 0

    @pragma "omp parallel num_threads(4) shared(a, b, c)" begin
        @pragma "omp sections" begin
            @pragma "omp section" begin
                a = 1
            end
            @pragma "omp section" begin
                b = 2
            end
            @pragma "omp section" begin
                c = 3
            end
        end
    end

    @CHECK_EQ(a, 1)
    @CHECK_EQ(b, 2)
    @CHECK_EQ(c, 3)

    TEST_PASS()
end

main()
