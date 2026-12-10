# Translated to Julia from libgomp/testsuite/libgomp.c/pr39591-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR other/39591
using OMP, Test

e::Int = 0
const a = zeros(Cint, 40)

function foo(array)
    @pragma "omp task" begin
        for j in 0:39
            if array[j+1] != 0x55555555
                @pragma "omp atomic" global e += 1
            end
        end
    end
end

function main()
    for k in 0:length(a)-1
        a[k+1] = 0x55555555
    end

    @pragma "omp parallel" begin
        @pragma "omp for schedule(dynamic)" for i in 0:49
            foo(a)
        end
    end
    @test e == 0
    return 0
end

main()
