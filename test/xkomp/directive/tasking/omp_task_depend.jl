# Translated to Julia from tests/directive/tasking/omp_task_depend.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# A producer/consumer chain over two scalar tokens.  The asserts inside the
# tasks hold only if the runtime honours the in/out ordering (they hold
# regardless of whether the tasks actually run in parallel).
#
# (`out` is used instead of `inout`; OpenMP treats them identically for
#  dependence computation.)
using OMP, Test
include("../../common.h.jl")

function test_depend()
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            x = 0
            y = 0

            # T1: produce x
            @pragma "omp task depend(out: x) shared(x) default(none)" begin
                @CHECK_EQ(x, 0)
                x = 1
            end

            # T2: read x, produce y   (must run after T1)
            @pragma "omp task depend(in: x) depend(out: y) shared(x, y) default(none)" begin
                @CHECK_EQ(x, 1)
                @CHECK_EQ(y, 0)
                y = 2
            end

            # T3: update x, read y     (must run after T1 and T2)
            @pragma "omp task depend(out: x) depend(in: y) shared(x, y) default(none)" begin
                @CHECK_EQ(x, 1)
                @CHECK_EQ(y, 2)
                x = 3
            end

            # T4: read final x         (must run after T3)
            @pragma "omp task depend(in: x) shared(x) default(none)" begin
                @CHECK_EQ(x, 3)
            end

            @pragma "omp taskwait"
            @CHECK_EQ(x, 3)
            @CHECK_EQ(y, 2)
        end
    end
end

for r in 1:REPETITIONS
    test_depend()
end
TEST_PASS()
