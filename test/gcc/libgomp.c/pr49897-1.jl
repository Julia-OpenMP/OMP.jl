# Translated to Julia from libgomp/testsuite/libgomp.c/pr49897-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/49897
using OMP, Test

function main()
    local y
    x = 0; sum = 0
    @pragma "omp parallel reduction(+: sum)" begin
        @pragma "omp for firstprivate(x) lastprivate(x, y)" for i in 0:9
            x = i
            y = 0
            @pragma "omp parallel reduction(+: sum)" begin
                @pragma "omp for firstprivate(y) lastprivate(y)" for j in 0:9
                    y = j
                    sum += y
                end
            end
        end
    end
    @test !(x != 9 || y != 9 || sum != 450)
    return 0
end

main()
