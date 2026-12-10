# Translated to Julia from openmp/runtime/test/tasking/issue-79416.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

a::Int = 0

function run(nteams, nth)
    global a = 0
    @pragma "omp teams num_teams(nteams)" begin
        @pragma "omp parallel num_threads(nth)" begin
            @pragma "omp task" begin
                @pragma "omp atomic" a += 1
            end
        end
    end
    @test a != 0
end

function main()
    for nteams in 1:2
        for nth in 1:3
            for i in 0:9
                run(nteams, nth)
            end
        end
    end
    return 0
end

@test main() == 0
