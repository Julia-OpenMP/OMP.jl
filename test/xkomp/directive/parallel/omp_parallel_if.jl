# Translated to Julia from tests/directive/parallel/omp_parallel_if.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

function main()
    cond = false   # runtime-false -> serialized parallel path
    who = -1
    nth = -1

    @pragma "omp parallel if(cond) num_threads(4) shared(who, nth)" begin
        who = omp_get_thread_num()
        nth = omp_get_num_threads()
    end

    @CHECK_EQ(who, 0)
    @CHECK_EQ(nth, 1)   # serialized -> single thread

    TEST_PASS()
end

main()
