# Translated to Julia from tests/directive/critical/omp_critical.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

function main()
    counter = 0
    nth = 0

    @pragma "omp parallel num_threads(4) shared(counter, nth)" begin
        if omp_get_thread_num() == 0
            nth = omp_get_num_threads()
        end

        for k in 0:LOOPCOUNT-1
            @pragma "omp critical" counter += 1   # serialized, so no lost updates
        end
    end

    @CHECK_EQ(counter, nth * LOOPCOUNT)

    TEST_PASS()
end

main()
