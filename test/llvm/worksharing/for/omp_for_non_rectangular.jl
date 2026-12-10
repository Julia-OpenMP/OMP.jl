# Translated to Julia from openmp/runtime/test/worksharing/for/omp_for_non_rectangular.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const N = 10
const arr = zeros(Int, N, N, N)

function collapsed(mp)
    Cnt = 0
    @pragma "omp for collapse(3)" for j in 0:mp-1
        for i in j:mp-1
            for i0 in 0:N-1
                arr[j+1, i+1, i0+1] = 1
                Cnt += 1
            end
        end
    end
    return Cnt
end

function test(mp)
    Failed = 0
    for j in 0:mp-1
        for i in 0:mp-1
            for i0 in 0:N-1
                if (i < j && arr[j+1, i+1, i0+1] == 0) || (i >= j && arr[j+1, i+1, i0+1] == 1)
                    continue
                end
                Failed += 1
            end
        end
    end
    return Failed
end

function main()
    Res = collapsed(N)
    return Res == N * (N + 1) && test(N) == 0
end

@test main() == 0
