# Translated to Julia from libgomp/testsuite/libgomp.c/loop-8.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const buf = zeros(Int, 256)

function foo()
    @pragma "omp for schedule(auto)" for i in 0:255
        buf[i+1] += i
    end
end

function main()
    @pragma "omp parallel for schedule(auto)" for i in 0:255
        buf[i+1] = i
    end
    @pragma "omp parallel num_threads(4)" foo()
    for i in 0:255
        @test buf[i+1] == 2 * i
    end
    return 0
end

main()
