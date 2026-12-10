# Translated to Julia from openmp/runtime/test/transform/flatten/final-values.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const output = String[]

function main()
    i = -1
    j = -1

    @pragma "omp flatten" for outer i in 0:1
        for outer j in 0:2
            if i == 1 && j == 2
                continue
            end
        end
    end

    push!(output, "i=$i j=$j")

    @pragma "omp flatten" for outer i in 5:-2:1
        for outer j in 7:-3:2
        end
    end

    push!(output, "descending-i=$i descending-j=$j")

    # An empty inner loop executes no body, but the outer loop still runs to
    # completion, so 'i' reaches its final value while 'j' keeps its value.
    Zero = 0
    @pragma "omp flatten" for outer i in 0:2
        for outer j in 0:Zero-1
        end
    end

    push!(output, "empty-inner-i=$i empty-inner-j=$j")

    # An empty outer loop never enters the body, so 'j' keeps the value from
    # before the nest.
    i = -1
    j = -1
    @pragma "omp flatten" for outer i in 0:Zero-1
        for outer j in 0:2
        end
    end

    push!(output, "empty-outer-i=$i empty-outer-j=$j")

    # The middle loop is empty, so the innermost loop never runs.
    k = -1
    i = -1
    j = -1
    @pragma "omp flatten depth(3)" for outer i in 0:1
        for outer j in 0:Zero-1
            for outer k in 0:2
            end
        end
    end

    push!(output, "mid-empty-i=$i mid-empty-j=$j mid-empty-k=$k")

    # Outer loop variable is new. The inner assignment is still skipped when
    # that outer loop is empty.
    j = -1
    @pragma "omp flatten" for ii in 0:Zero-1
        for outer j in 0:2
        end
    end

    push!(output, "decl-outer-j=$j")
end

main()
# Julia's `for outer`: last value of the range (C: exit value); an empty loop assigns nothing
@test output == [
    "i=1 j=2",
    "descending-i=1 descending-j=4",
    "empty-inner-i=2 empty-inner-j=4",
    "empty-outer-i=-1 empty-outer-j=-1",
    "mid-empty-i=1 mid-empty-j=-1 mid-empty-k=-1",
    "decl-outer-j=-1",
]
