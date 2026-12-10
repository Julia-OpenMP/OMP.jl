# Translated to Julia from openmp/runtime/test/transform/fuse/nested-fuse-finals.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# Loop variables after nested fuse constructs hold their loop-exit values
# (OpenMP 6.0): the inner fuse's finalization runs right after its fused loop,
# both when it follows and when it precedes the outer fused range.
using OMP, Test

const output = String[]

function test_nested_fuse_post()
    i, j, k, l, m = -1, -1, -1, -1, -1
    @pragma "omp fuse looprange(1, 2)" begin
        for outer i in 0:3
        end
        for outer j in 0:5
        end
        @pragma "omp fuse looprange(1, 2)" begin
            for outer k in 0:7
            end
            for outer l in 0:11
            end
            for outer m in 0:4
            end
        end
    end
    push!(output, "post: i=$i j=$j k=$k l=$l m=$m")
end

function test_nested_fuse_pre_read()
    i, j, k, l, m = -1, -1, -1, -1, -1
    count = 0
    @pragma "omp fuse looprange(3, 2)" begin
        @pragma "omp fuse looprange(1, 2)" begin
            for outer i in 0:9
            end
            for outer j in 0:14
            end
            # Reads i: must observe its loop-exit value.
            for outer k in 0:i-1
                count += 1
            end
        end
        for outer l in 0:3
        end
        for outer m in 0:5
        end
    end
    push!(output, "pre: count=$count i=$i j=$j k=$k l=$l m=$m")
end

# split inside fuse is not supported yet; split follows the fuse here.
function test_fuse_then_split()
    i, j, k = -1, -1, -1
    @pragma "omp fuse looprange(1, 2)" begin
        for outer i in 0:3
        end
        for outer j in 0:5
        end
    end
    @pragma "omp split counts(3, omp_fill)" for outer k in 0:9
    end
    push!(output, "split: i=$i j=$j k=$k")
end

function main()
    test_nested_fuse_post()
    test_nested_fuse_pre_read()
    test_fuse_then_split()
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "post: i=3 j=5 k=7 l=11 m=4",
    "pre: count=9 i=9 j=14 k=8 l=3 m=5",
    "split: i=3 j=5 k=9",
]
