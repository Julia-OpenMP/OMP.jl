# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/nothing-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

@pragma "omp nothing"

struct S
    @pragma "omp nothing"
    s::Int
end

function foo(i)
    @pragma "omp nothing"
    if false
        @pragma "omp nothing"
        i += 1
    end
    if true
    else
        @pragma "omp nothing"
        i += 1
    end
    while true  # switch (0) { default: break; }
        @pragma "omp nothing"
        break
    end
    while false
        @pragma "omp nothing"
        i += 1
    end
    while false  # for (; 0;)
        @pragma "omp nothing"
        i += 1
    end
    @label lab
    @pragma "omp nothing"
    i += 1
    return i
end

function main()
    @test foo(5) == 6 && foo(-2) == -1
end

main()
