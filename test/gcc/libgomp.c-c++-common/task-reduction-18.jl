# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-18.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

a::Int = 0

function main()
    @pragma "omp task" begin
        @pragma "omp taskgroup task_reduction(+: a)" begin
            @pragma "omp task in_reduction(+: a)" global a += 1
        end
    end
end

main()
