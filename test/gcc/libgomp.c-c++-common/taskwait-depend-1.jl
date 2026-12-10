# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskwait-depend-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    local a, b, c, d
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp task depend(out: a)" a = 6
            @pragma "omp task depend(out: b)" b = 7
            @pragma "omp task depend(out: c)" c = 8
            @pragma "omp taskwait depend(in: a, c)"
            d = a + c
            @pragma "omp task depend(out: a)" a = 9
            @pragma "omp task depend(out: c)" c = 10
        end
    end
    @test a == 9 && b == 7 && c == 10 && d == 6 + 8
end

main()
