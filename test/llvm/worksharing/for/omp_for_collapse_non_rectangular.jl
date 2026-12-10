# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_collapse_non_rectangular.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const N = 3

const arr = zeros(Int, N, N, N)
function main()
    @pragma "omp for collapse(3)" for i in Cuint(0):Cuint(N - 1)
        for j in i:Cuint(N - 1)
            for k in j:Cuint(N - 1)
                arr[i+1, j+1, k+1] = 1
            end
        end
    end
    num_failed = 0
    for i in Cuint(0):Cuint(N - 1)
        for j in Cuint(0):Cuint(N - 1)
            for k in Cuint(0):Cuint(N - 1)
                if (arr[i+1, j+1, k+1] == (j >= i && k >= j) ? 0 : 1) != 0
                    num_failed += 1
                end
            end
        end
    end

    return num_failed
end

@test main() == 0
