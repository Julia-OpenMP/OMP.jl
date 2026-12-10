# Translated to Julia from libgomp/testsuite/libgomp.c/collapse-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    l = 0
    a = zeros(Int, 3, 3, 3)

    @pragma "omp parallel for collapse(4 - 1) schedule(static, 4)" for i in 0:1
        for j in 0:1
            for k in 0:1
                a[i+1, j+1, k+1] = i + j * 4 + k * 16
            end
        end
    end
    @pragma "omp parallel" begin
        @pragma "omp for collapse(2) reduction(|: l) private(k)" for i in 0:1
            for j in 0:1
                for k in 0:1
                    if a[i+1, j+1, k+1] != i + j * 4 + k * 16
                        l = 1
                    end
                end
            end
        end
    end
    @test l == 0
    return 0
end

main()
