# Translated to Julia from openmp/runtime/test/transform/fuse/reverse-zero-trip.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# A reverse consumed by fuse: its variable is not assigned for a zero-trip
# loop, and runtime bounds are captured.
using OMP, Test

const output = String[]

function test_in_range_reverse_zero_trip(n)
    i, j = 77, 88
    @pragma "omp fuse" begin
        for outer i in 0:4
        end
        @pragma "omp reverse" for outer j in 0:n-1
        end
    end
    push!(output, "in_range_zero: i=$i j=$j")
end

function test_out_of_range_reverse_zero_trip(n)
    i, j, k = 77, 88, 99
    @pragma "omp fuse looprange(1, 2)" begin
        for outer i in 0:4
        end
        for outer j in 0:5
        end
        @pragma "omp reverse" for outer k in 0:n-1
        end
    end
    push!(output, "out_of_range_zero: i=$i j=$j k=$k")
end

function test_out_of_range_reverse_captured_step(start, stop, step)
    i, j, k = -1, -1, -1
    @pragma "omp fuse looprange(1, 2)" begin
        for outer i in 0:3
        end
        for outer j in 0:5
        end
        @pragma "omp reverse" for outer k in start:step:stop-1
        end
    end
    push!(output, "out_of_range_step: i=$i j=$j k=$k")
end

function test_in_range_reverse_captured_bound(n)
    i, j = -1, -1
    @pragma "omp fuse" begin
        for outer i in 0:9
        end
        @pragma "omp reverse" for outer j in 0:n
        end
    end
    push!(output, "captured_bound n=$n: i=$i j=$j")
end

function main()
    test_in_range_reverse_zero_trip(0)
    test_out_of_range_reverse_zero_trip(0)
    test_out_of_range_reverse_captured_step(1, 10, 2)
    test_in_range_reverse_captured_bound(7)
    test_in_range_reverse_captured_bound(-1)
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "in_range_zero: i=4 j=88",
    "out_of_range_zero: i=4 j=5 k=99",
    "out_of_range_step: i=3 j=5 k=9",
    "captured_bound n=7: i=9 j=7",
    "captured_bound n=-1: i=9 j=-1",
]
