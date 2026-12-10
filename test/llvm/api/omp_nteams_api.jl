# Translated to Julia from openmp/runtime/test/api/omp_nteams_api.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function main()
    iset = 5
    omp_set_num_teams(iset)
    iget = omp_get_max_teams()
    @test iset == iget
    iset = 7
    omp_set_teams_thread_limit(iset)
    iget = omp_get_teams_thread_limit()
    @test iset == iget
    return 0
end

main()
