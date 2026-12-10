# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-mutexinout-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    local a, b
    c = 0
    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp barrier"
        @pragma "omp single" begin
            @pragma "omp task depend(out: a)" begin
                a = 0
                for i in 0:524287
                    a += 1
                end
            end
            @pragma "omp task depend(out: b)" begin
                b = 0
                for i in 0:63
                    b += 1
                end
            end
            @pragma "omp task depend(in: a) depend(mutexinoutset: c)" begin
                d = c
                for i in 0:524288+64-a-1
                    d += 1
                end
                c = d
            end
            @pragma "omp task depend(in: b) depend(mutexinoutset: c)" begin
                d = c
                for i in 0:524288+64-b-1
                    d += 1
                end
                c = d
            end
        end
    end
    @test c == 524288 + 64
end

main()
