# Translated to Julia from openmp/runtime/test/parallel/bug63197.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# This code tests that state pushed for the num_threads clause does not
# reach the next parallel region. omp_get_max_threads() + 1 can never
# be chosen as team size for the second parallel and could only be the
# result of some left-over state from the first parallel.
using OMP, Test

function main()
    N = omp_get_max_threads()
    passed = false  # printed "PASS" in the original
    @pragma "omp parallel num_threads(N + 1) if(false)" begin
        @pragma "omp single" begin
            omp_get_num_threads()
        end
    end

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            if omp_get_num_threads() <= N
                passed = true
            end
        end
    end
    return passed
end

@test main()
