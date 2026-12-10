# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-mutexinout-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    local a, b, c, d
    @pragma "omp parallel num_threads(6)" begin
        @pragma "omp single" begin
            @pragma "omp task depend(out: c)" c = 1
            @pragma "omp task depend(out: a)" a = 2
            @pragma "omp task depend(out: b)" b = 3
            # The above 3 tasks can be scheduled in any order.
            @pragma "omp task depend(in: a) depend(mutexinoutset: c)" c += a
            @pragma "omp task depend(in: b) depend(mutexinoutset: c)" c += b
            # The above 2 tasks are mutually exclusive and need to wait
            # for the first and second or first and third tasks respectively.
            @pragma "omp task depend(in: c)" d = c
            # The above task needs to wait for the mutexinoutset tasks.
        end
    end
    @test d == 6
end

main()
