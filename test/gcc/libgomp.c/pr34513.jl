# Translated to Julia from libgomp/testsuite/libgomp.c/pr34513.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c++/34513
using OMP, Test

errors::Int = 0
thrs::Int = 4

# static variable of the parallel region
shrd::Int = 0

function main()
    omp_set_dynamic(0)

    @pragma "omp parallel num_threads(thrs)" begin
        @pragma "omp atomic" global shrd += 1

        @pragma "omp barrier"

        if shrd != thrs
            @pragma "omp atomic" global errors += 1
        end
    end

    @test errors == 0
    return 0
end

main()
