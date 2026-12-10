# Translated to Julia from openmp/runtime/test/threadprivate/omp_threadprivate.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Threadprivate is tested in 2 ways:
# 1. The global variable declared as threadprivate should have
#  local copy for each thread. Otherwise race condition and
#  wrong result.
# 2. If the value of local copy is retained for the two adjacent
#  parallel regions
using OMP, Test
include("../omp_testsuite.h.jl")

sum0::Int = 0
myvalue::Int = 0

@pragma "omp threadprivate(sum0)"
@pragma "omp threadprivate(myvalue)"

function test_omp_threadprivate()
    sum = 0
    local data, size
    num_failed = 0
    omp_set_dynamic(0)

    @pragma "omp parallel private(i)" begin
        global sum0 = 0
        @pragma "omp for" for i in 1:LOOPCOUNT
            global sum0 = sum0 + i
        end
        @pragma "omp critical" begin
            sum = sum + sum0
        end
    end
    known_sum = (LOOPCOUNT * (LOOPCOUNT + 1)) ÷ 2

    # the next parallel region is just used to get the number of threads
    omp_set_dynamic(0)
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            size = omp_get_num_threads()
            data = Vector{Int}(undef, size)
        end
    end

    Libc.srand(45)
    for iter in 0:99
        my_random = Libc.rand()  # random number generator is
                                 # called inside serial region

        # the first parallel region is used to initialize myvalue
        # and the array with my_random+rank
        @pragma "omp parallel" begin
            rank = omp_get_thread_num()
            global myvalue = data[rank+1] = my_random + rank
        end

        # the second parallel region verifies that the
        # value of "myvalue" is retained
        @pragma "omp parallel reduction(+: num_failed)" begin
            rank = omp_get_thread_num()
            num_failed = num_failed + (myvalue != data[rank+1])
        end
    end
    return known_sum == sum && num_failed == 0
end

for _ in 1:REPETITIONS
    @test test_omp_threadprivate()
end
