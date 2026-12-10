# Translated to Julia from tests/directive/tasking/omp_taskwait.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# taskwait must block until the child tasks generated so far have completed.
# A child writes a value after a short sleep; without taskwait the parent would
# race, with taskwait it must observe the write.
using OMP, Test
include("../../common.h.jl")

function test_taskwait()
    a = 0
    b = 0

    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp task shared(a) default(none)" begin
                Libc.systemsleep(0.010)
                a = 11
            end
            @pragma "omp task shared(b) default(none)" begin
                Libc.systemsleep(0.010)
                b = 22
            end

            @pragma "omp taskwait"
            @CHECK_EQ(a, 11)
            @CHECK_EQ(b, 22)
        end
    end
end

for r in 1:REPETITIONS
    test_taskwait()
end
TEST_PASS()
