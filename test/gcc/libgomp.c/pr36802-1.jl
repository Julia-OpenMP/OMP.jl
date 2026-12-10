# Translated to Julia from libgomp/testsuite/libgomp.c/pr36802-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/36802
using OMP, Test

function foo(k)
    i = 0
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            if k == 0
                for j in 0:9
                    @pragma "omp task" if j == 4
                        i += 1
                    end
                end
            else
                i += 1
            end
        end
    end
    return i
end

function main()
    @test foo(0) == 1
    @test foo(1) == 1
    return 0
end

main()
