# Translated to Julia from libgomp/testsuite/libgomp.c/pr39591-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR other/39591
using OMP, Test

e::Int = 0

function main()
    @pragma "omp parallel" begin
        array = Vector{Cint}(undef, 40)
        for i in 0:length(array)-1
            array[i+1] = 0x55555555
        end

        @pragma "omp for schedule(dynamic)" for i in 0:49
            @pragma "omp task shared(array)" begin
                for j in 0:length(array)-1
                    if array[j+1] != 0x55555555
                        @pragma "omp atomic" global e += 1
                    end
                end
            end
        end
    end
    @test e == 0
    return 0
end

main()
