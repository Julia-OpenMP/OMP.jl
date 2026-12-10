# Translated to Julia from openmp/runtime/test/api/omp_get_wtime.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

const NTIMES = 100

macro ASSERT_CMP(cmp)
    return :($(esc(cmp)) || return 1)
end

function main()
    for i in 0:NTIMES-1
        start = omp_get_wtime()
        @ASSERT_CMP(start >= 0.0)
        end_ = omp_get_wtime()
        while end_ == start
            @ASSERT_CMP(end_ >= 0.0)
            end_ = omp_get_wtime()
        end
        @ASSERT_CMP(end_ >= 0.0)
        @ASSERT_CMP(end_ > start)
    end

    return 0
end

@test main() == 0
