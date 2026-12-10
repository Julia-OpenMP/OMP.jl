# Translated to Julia from libgomp/testsuite/libgomp.c/pr49898-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/49898
using OMP, Test

function main()
    sum = 0
    @pragma "omp parallel" begin
        @pragma "omp for reduction(+: sum)" for i in 0:9
            @pragma "omp parallel" begin
                @pragma "omp for reduction(+: sum)" for j in 0:9
                    sum += j
                end
            end
        end
    end
    @test sum == 450
    return 0
end

main()
