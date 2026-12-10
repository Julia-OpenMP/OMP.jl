# Translated to Julia from tests/directive/parallel/omp_parallel_nested.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Nested parallelism is implementation-defined and disabled by default, so an
# inner `parallel` runs with a one-thread team.  XKOMP serializes the nested
# region in the encountering thread (src/xkomp/parallel.cc).  This test pins
# that conformant behaviour and checks the inner regions all execute.
using OMP, Test
include("../../common.h.jl")

function test_nested()
    inner_runs = zeros(Int, XKOMP_TEST_MAXT)
    inner_size_ok = zeros(Int, XKOMP_TEST_MAXT)

    outer_size = 0

    @pragma "omp parallel num_threads(4) shared(inner_runs, inner_size_ok, outer_size)" begin
        otid = omp_get_thread_num()
        if otid == 0
            outer_size = omp_get_num_threads()
        end

        # each outer thread opens its own (serialized) inner region
        @pragma "omp parallel num_threads(3)" begin
            isize = omp_get_num_threads()

            # nested parallelism disabled -> a single-thread inner team
            if isize == 1 && omp_get_thread_num() == 0
                inner_size_ok[otid+1] = 1
            end

            @pragma "omp atomic" inner_runs[otid+1] += 1
        end
    end

    @CHECK(outer_size >= 1)
    for i in 0:outer_size-1
        @CHECK_EQ(inner_size_ok[i+1], 1)  # inner team had exactly 1 thread
        @CHECK_EQ(inner_runs[i+1], 1)     # inner body ran once for that outer thread
    end
end

for r in 1:REPETITIONS
    test_nested()
end
TEST_PASS()
