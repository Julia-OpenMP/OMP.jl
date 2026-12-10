# Translated to Julia from tests/directive/tasking/omp_task_depend_inoutset.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Pattern:  producer (out)  ->  N inoutset tasks (run after producer, mutually
# concurrent)  ->  consumer (in, runs after the whole inoutset set).
# The consumer must observe every inoutset task as completed.
using OMP, Test
include("../../common.h.jl")

const M = 8

function test_inoutset()
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            x = 0            # dependency token
            produced = 0     # set by the producer
            set_count = 0    # bumped by each inoutset task
            consumer_saw = -1

            # producer
            @pragma "omp task depend(out: x) shared(produced) default(none)" begin
                produced = 1
            end

            # inoutset set: each runs after the producer; siblings may overlap
            for i in 0:M-1
                @pragma "omp task depend(inoutset: x) firstprivate(i) shared(produced, set_count) default(none)" begin
                    @CHECK_EQ(produced, 1)   # ordered after producer
                    @pragma "omp atomic" set_count += 1   # concurrent -> atomic
                end
            end

            # consumer: must run after the entire inoutset set
            @pragma "omp task depend(in: x) shared(set_count, consumer_saw) default(none)" begin
                consumer_saw = set_count
            end

            @pragma "omp taskwait"
            @CHECK_EQ(set_count, M)
            @CHECK_EQ(consumer_saw, M)
        end
    end
end

for r in 1:REPETITIONS
    test_inoutset()
end
TEST_PASS()
