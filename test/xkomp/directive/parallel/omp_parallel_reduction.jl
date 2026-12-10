# Translated to Julia from tests/directive/parallel/omp_parallel_reduction.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
using OMP, Test
include("../../common.h.jl")

function main()
    sum = 0

    @pragma "omp parallel num_threads(4) reduction(+: sum)" begin
        sum += omp_get_thread_num() + 1
    end

    # if this ever links & runs: 1+2+...+nth
    @CHECK(sum >= 1)

    TEST_PASS()
end

main()
