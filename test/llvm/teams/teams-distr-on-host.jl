# Translated to Julia from openmp/runtime/test/teams/teams-distr-on-host.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# The test supposes no offload, pure host execution.
# It checks that the bug in implementation of distribute construct is fixed.
using OMP, Test

function main()
    size = 4
    wrong_counts = 0
    omp_set_num_threads(2)
    @pragma "omp parallel reduction(+: wrong_counts)" begin
        A = Vector{Int}(undef, size)
        th = omp_get_thread_num()
        for i in 0:size-1
            A[i+1] = 0
        end

        @pragma "omp target teams distribute map(tofrom: A[1:size]) private(i)" for i in 0:size-1
            A[i+1] = i
        end
        @pragma "omp critical" begin
            for i in 0:size-1
                if A[i+1] != i
                    wrong_counts += 1
                end
            end
        end
    end
    return wrong_counts
end

@test main() == 0
