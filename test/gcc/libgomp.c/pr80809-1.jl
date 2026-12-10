# Translated to Julia from libgomp/testsuite/libgomp.c/pr80809-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/80809
using OMP, Test

function foo(x)
    v = Vector{Int}(undef, x); w = Vector{Vector{Int}}(undef, 16)
    for i in 0:x-1
        v[i+1] = i
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for i in 0:15
                # Make sure v is implicitly determined shared in task, because it
                # is shared on the parallel.
                @pragma "omp task private(j)" w[i+1] = v
            end
        end
    end
    for i in 0:15
        @test w[i+1] === v
    end
end

function main()
    foo(4)
    foo(27)
    foo(196)
    return 0
end

main()
